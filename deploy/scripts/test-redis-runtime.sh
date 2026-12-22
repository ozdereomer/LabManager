#!/usr/bin/env bash
# Only disposable containers and volumes created by this invocation are removed.
set -Eeuo pipefail
umask 077
trap 'echo "::error::Disposable Redis test failed at line $LINENO" >&2' ERR
image="$(docker image inspect "${1:?Provide a local candidate image}" --format '{{.Id}}')"
test "$(docker image inspect "$image" --format '{{.Config.User}}')" = redis
volume=""
data=""
container=""

cleanup() {
    local status=$?
    trap - EXIT
    if [[ -n "$container" ]]; then
        docker rm -fv "$container" >/dev/null || status=1
    fi
    if [[ -n "$data" ]]; then
        docker volume rm "$data" >/dev/null || status=1
    fi
    if [[ -n "$volume" ]]; then
        docker volume rm "$volume" >/dev/null || status=1
    fi
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

volume="$(docker volume create)"
[[ "$volume" =~ ^[0-9a-f]{64}$ ]]
export REDISCLI_AUTH
REDISCLI_AUTH="$(openssl rand -hex 32)"
digest="$(printf %s "$REDISCLI_AUTH" | sha256sum | cut -d' ' -f1)"
isolation=(--pull never --network none --read-only --cap-drop ALL
           --security-opt no-new-privileges:true --pids-limit 128 --memory 128m)

# Redis owns the fresh /data volume. Write the synthetic ACL before mounting
# this volume read-only into the test server. No host credentials are used.
printf 'user default off\nuser labmanager on #%s ~labmanager:ratelimit:* -@all +ping +get +set\n' "$digest" |
    docker run --rm -i "${isolation[@]}" -v "$volume:/data" --entrypoint sh "$image" -ec '
        test "$(id -u):$(id -g)" = 999:1000
        umask 027
        cat > /data/users.acl
        test "$(stat -c "%a" /data/users.acl)" = 640
    '

# Match the explicit writable /data mount in Compose. Docker may make an
# implicit image volume read-only when the root filesystem is read-only.
data="$(docker volume create)"
[[ "$data" =~ ^[0-9a-f]{64}$ ]]
docker run --rm "${isolation[@]}" -v "$data:/data:rw" --entrypoint sh "$image" -ec '
    test -w /data
    test ! -w /etc
'

container="$(docker run -d "${isolation[@]}" -v "$data:/data:rw" -v "$volume:/etc/redis:ro" "$image" \
    redis-server --protected-mode yes --appendonly yes --appendfsync everysec \
    --maxmemory 64mb --maxmemory-policy noeviction --aclfile /etc/redis/users.acl)"
[[ "$container" =~ ^[0-9a-f]{64}$ ]]
cli() {
    printf '%s\n' "$REDISCLI_AUTH" | docker exec -i "$container" sh -ec '
        IFS= read -r REDISCLI_AUTH
        export REDISCLI_AUTH
        exec redis-cli --raw --user labmanager "$@"
    ' sh "$@"
}
ready() {
    for _ in {1..30}; do
        if [[ "$(docker inspect --format '{{.State.Running}}' "$container")" != true ]]; then
            echo "::error::Redis fixture exited before readiness" >&2
            return 1
        fi
        case "$(cli ping 2>/dev/null)" in
            PONG) return 0 ;;
            NOAUTH*|WRONGPASS*) echo "::error::Redis fixture authentication rejected" >&2; return 1 ;;
        esac
        sleep 1
    done
    return 1
}
ready
test "$(docker exec "$container" id -u)" = 999
[[ "$(docker exec "$container" redis-cli --raw ping)" == NOAUTH* ]]
[[ "$(cli get outside)" == NOPERM* ]]
[[ "$(cli config get maxmemory)" == NOPERM* ]]
test "$(cli set labmanager:ratelimit:fixture retained)" = OK
docker restart "$container" >/dev/null
ready
test "$(cli get labmanager:ratelimit:fixture)" = retained
echo 'PASS: Redis identity, restricted commands and keys, AOF recovery'
