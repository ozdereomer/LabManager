#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
TESTS="$ROOT/deploy/alertmanager/tests"

IMAGE="prom/alertmanager:v0.35.1@sha256:4e3d029e69c7f61dd53a2b31a3dc427a2b81736cffca185c0854075e07969e36"

TEST_DIR="$(mktemp -d)"
CONTAINER="labmanager-alertmanager-test-$$"
CREATED=0

cleanup() {
    local status=$?

    trap - EXIT

    if [[ "$CREATED" -eq 1 ]]; then
        if [[ "$status" -ne 0 ]]; then
            docker logs --tail 50 "$CONTAINER" || true
        fi

        if docker rm -fv "$CONTAINER" >/dev/null; then
            echo "PASS: Test container removed"
        else
            status=1
        fi
    fi

    rm -rf "$TEST_DIR"

    exit "$status"
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

chmod 755 "$TEST_DIR"

python3 "$TESTS/build-test-config.py" \
    > "$TEST_DIR/alertmanager.yml"

chmod 644 "$TEST_DIR/alertmanager.yml"

echo "--- VALIDATE ISOLATED CONFIGURATION ---"

docker run --rm \
    --network none \
    --read-only \
    --cap-drop ALL \
    --security-opt no-new-privileges \
    -v "$TEST_DIR:/config:ro" \
    --entrypoint /bin/amtool \
    "$IMAGE" \
    check-config /config/alertmanager.yml

echo "--- START ISOLATED ALERTMANAGER ---"

docker run -d \
    --name "$CONTAINER" \
    --network none \
    --read-only \
    --user 65534:65534 \
    --cap-drop ALL \
    --security-opt no-new-privileges \
    --memory 256m \
    --cpus 1 \
    --tmpfs /alertmanager:rw,nosuid,nodev,noexec,size=64m,uid=65534,gid=65534,mode=0700 \
    -v "$TEST_DIR:/config:ro" \
    "$IMAGE" \
    --config.file=/config/alertmanager.yml \
    --storage.path=/alertmanager \
    --cluster.listen-address= \
    --web.listen-address=127.0.0.1:9093

CREATED=1

echo "--- WAIT FOR ALERTMANAGER READINESS ---"

READY=0

for attempt in $(seq 1 30); do
    if docker exec "$CONTAINER" \
        wget -q -O /dev/null \
        127.0.0.1:9093/-/ready; then
        READY=1
        break
    fi

    sleep 1
done

if [[ "$READY" -ne 1 ]]; then
    echo "FAIL: Alertmanager readiness"
    exit 1
fi

echo "PASS: Alertmanager is ready"

echo "--- VERIFY CONTAINER ISOLATION ---"

[[ "$(docker inspect "$CONTAINER" \
    --format '{{.HostConfig.NetworkMode}}')" == "none" ]]

[[ "$(docker inspect "$CONTAINER" \
    --format '{{.HostConfig.ReadonlyRootfs}}')" == "true" ]]

[[ "$(docker inspect "$CONTAINER" \
    --format '{{.Config.User}}')" == "65534:65534" ]]

[[ "$(docker inspect "$CONTAINER" \
    --format '{{len .HostConfig.PortBindings}}')" == "0" ]]

echo "PASS: Container isolation verified"

echo "--- VERIFY EMPTY ALERT STATE ---"

INITIAL_ALERTS="$(docker exec "$CONTAINER" \
    wget -q -O - 127.0.0.1:9093/api/v2/alerts)"

if [[ "$INITIAL_ALERTS" != "[]" ]]; then
    echo "FAIL: Unexpected initial alerts"
    exit 1
fi

echo "PASS: Initial alert state is empty"

echo "--- RUN INHIBITION TESTS ---"

python3 "$TESTS/test-inhibition.py" "$CONTAINER"

echo "PASS: Inhibition integration test suite completed"
