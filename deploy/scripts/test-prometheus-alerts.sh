#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

DEFAULT_IMAGE="prom/prometheus@sha256:fa3302279710be2f21a8301ec17a8b4f2301fd829bd113839b3b6b02b6f191a2"
IMAGE="${LABMANAGER_PROMETHEUS_TEST_IMAGE:-$DEFAULT_IMAGE}"

if [ "$IMAGE" = "$DEFAULT_IMAGE" ]; then
    docker image inspect "$IMAGE" >/dev/null 2>&1 || docker pull "$IMAGE"
fi

IMAGE="$(docker image inspect "$IMAGE" --format '{{.Id}}')"
echo "Prometheus test image: $IMAGE"

run_promtool() {
    docker run --rm --pull never \
        --network none \
        --read-only \
        --tmpfs /tmp:rw,noexec,nosuid,nodev,size=128m \
        --cap-drop ALL \
        --security-opt no-new-privileges \
        -v "$ROOT/deploy/prometheus/rules:/alerting/rules:ro" \
        -v "$ROOT/deploy/prometheus/tests:/alerting/tests:ro" \
        --workdir /alerting/tests \
        --entrypoint /bin/promtool \
        "$IMAGE" "$@"
}

echo "--- PROMETHEUS VERSION ---"

run_promtool --version

echo "--- VALIDATE PROMETHEUS ALERT RULES ---"

run_promtool check rules \
    /alerting/rules/application-alerts.yml \
    /alerting/rules/infrastructure-alerts.yml \
    /alerting/rules/backup-alerts.yml \
    /alerting/rules/certificate-alerts.yml

echo "--- RUN PROMETHEUS ALERT TESTS ---"

run_promtool test rules \
    application-alerts.test.yml \
    infrastructure-alerts.test.yml \
    backup-alerts.test.yml \
    certificate-alerts.test.yml

echo "PASS: Prometheus alert test suite completed"
