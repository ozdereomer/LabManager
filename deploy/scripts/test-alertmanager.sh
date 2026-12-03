#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

IMAGE="prom/alertmanager:v0.35.1@sha256:4e3d029e69c7f61dd53a2b31a3dc427a2b81736cffca185c0854075e07969e36"

echo "--- ALERTMANAGER VERSION ---"

docker run --rm \
    --network none \
    --read-only \
    --cap-drop ALL \
    --security-opt no-new-privileges \
    --entrypoint /bin/amtool \
    "$IMAGE" --version

echo "--- ALERTMANAGER CONFIGURATION VALIDATION ---"

docker run --rm \
    --network none \
    --read-only \
    --cap-drop ALL \
    --security-opt no-new-privileges \
    -v "$ROOT/deploy/alertmanager:/config:ro" \
    --entrypoint /bin/amtool \
    "$IMAGE" \
    check-config /config/alertmanager.yml

echo "PASS: Alertmanager configuration valid"

echo "--- ALERTMANAGER ROUTING TESTS ---"

bash "$ROOT/deploy/alertmanager/tests/test-routing.sh"

echo "--- ALERTMANAGER INHIBITION TESTS ---"

bash "$ROOT/deploy/alertmanager/tests/test-inhibition.sh"

echo
echo "PASS: Complete Alertmanager test suite"
