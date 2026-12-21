#!/usr/bin/env bash

set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

IMAGE="prom/alertmanager:v0.35.1@sha256:4e3d029e69c7f61dd53a2b31a3dc427a2b81736cffca185c0854075e07969e36"

PASSED=0

test_route() {
    local alert="$1"
    local severity="$2"
    local component="$3"
    local output

    local labels=(
        "alertname=$alert"
        "component=$component"
    )

    if [[ "$severity" != "missing" ]]; then
        labels+=("severity=$severity")
    fi

    output="$(docker run --rm \
        --network none \
        --read-only \
        --cap-drop ALL \
        --security-opt no-new-privileges \
        -v "$ROOT/deploy/alertmanager:/config:ro" \
        --entrypoint /bin/amtool \
        "$IMAGE" \
        config routes test \
        --config.file=/config/alertmanager.yml \
        --tree \
        --verify.receivers=gmail-notifications \
        "${labels[@]}")"

    case "$severity" in
        critical|warning)
            if ! grep -Fq \
                "{severity=\"$severity\"}" <<< "$output"; then
                echo "FAIL: Incorrect route for $alert"
                exit 1
            fi
            ;;
        *)
            if ! grep -Fq \
                "default-route" <<< "$output"; then
                echo "FAIL: Missing default route"
                exit 1
            fi

            if grep -Fq '{severity=' <<< "$output"; then
                echo "FAIL: Unexpected child route"
                exit 1
            fi
            ;;
    esac

    PASSED=$((PASSED + 1))
    echo "PASS: $alert ($severity)"
}

echo "--- APPLICATION ALERT ROUTING ---"

test_route LabManagerAPIDown critical api
test_route LabManagerHighErrorRate warning api
test_route LabManagerHighLatency warning api
test_route LabManagerRateLimiterBackendError critical redis

echo "--- INFRASTRUCTURE ALERT ROUTING ---"

test_route LabManagerNodeExporterDown critical infrastructure
test_route LabManagerHighCPUUsage warning infrastructure
test_route LabManagerHighMemoryUsage warning infrastructure
test_route LabManagerCriticalMemoryUsage critical infrastructure
test_route LabManagerLowDiskSpace warning infrastructure
test_route LabManagerCriticalDiskSpace critical infrastructure
test_route LabManagerTextfileCollectorError warning infrastructure

echo "--- BACKUP AND RECOVERY ALERT ROUTING ---"

test_route LabManagerBackupFailed critical backup
test_route LabManagerBackupStale critical backup
test_route LabManagerRestoreFailed critical restore
test_route LabManagerRestoreStale critical restore
test_route LabManagerBackupMetricsMissing warning backup
test_route LabManagerRestoreMetricsMissing warning restore

echo "--- CERTIFICATE SECURITY ALERT ROUTING ---"

test_route LabManagerTLSCertificateExpiringSoon warning tls
test_route LabManagerTLSCAExpiringSoon warning tls
test_route LabManagerTLSCertificateInvalid critical tls
test_route LabManagerTLSCertificateCheckFailed critical tls
test_route LabManagerTLSCertificateCheckStale warning tls
test_route LabManagerTLSCertificateMetricsMissing critical tls

echo "--- DEFAULT ROUTING ---"

test_route LabManagerTestMissingSeverity missing test
test_route LabManagerTestUnknownSeverity info test

if [[ "$PASSED" -ne 25 ]]; then
    echo "FAIL: Unexpected test count: $PASSED"
    exit 1
fi

echo
echo "PASS: All $PASSED Alertmanager routing tests"
