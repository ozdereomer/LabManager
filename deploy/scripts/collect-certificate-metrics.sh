#!/usr/bin/env bash

set -Eeuo pipefail
umask 077

BASE="${LABMANAGER_TLS_DIR:-/etc/labmanager-monitoring}"
METRICS_DIR="${LABMANAGER_METRICS_DIR:-/var/lib/labmanager/metrics}"

test -d "$METRICS_DIR"

exec 9>"$METRICS_DIR/.certificate-metrics.lock"
flock -w 30 9

TEMP_FILE=$(mktemp "$METRICS_DIR/.certificate-metrics.XXXXXX")

trap 'rm -f -- "$TEMP_FILE"' EXIT

NOW=$(date +%s)
SUCCESS=1

{
    echo '# HELP labmanager_tls_certificate_expiry_timestamp_seconds Certificate expiration Unix timestamp.'
    echo '# TYPE labmanager_tls_certificate_expiry_timestamp_seconds gauge'

    echo '# HELP labmanager_tls_certificate_valid Certificate currently valid.'
    echo '# TYPE labmanager_tls_certificate_valid gauge'

    echo '# HELP labmanager_tls_check_success Certificate collection success.'
    echo '# TYPE labmanager_tls_check_success gauge'

    echo '# HELP labmanager_tls_check_timestamp_seconds Last certificate check Unix timestamp.'
    echo '# TYPE labmanager_tls_check_timestamp_seconds gauge'
} > "$TEMP_FILE"

collect_certificate() {
    local NAME="$1"
    local FILE="$2"
    local END_DATE
    local END_EPOCH
    local VALID=0

    if END_DATE=$(openssl x509 \
        -in "$FILE" -noout -enddate 2>/dev/null) &&
        END_EPOCH=$(date -d "${END_DATE#notAfter=}" +%s)
    then
        printf 'labmanager_tls_certificate_expiry_timestamp_seconds{certificate="%s"} %s\n' \
            "$NAME" "$END_EPOCH" >> "$TEMP_FILE"

        case "$NAME" in
            ca)
                if openssl verify -check_ss_sig \
                    -CAfile "$FILE" "$FILE" \
                    >/dev/null 2>&1
                then
                    VALID=1
                fi
                ;;
            server)
                if openssl verify \
                    -purpose sslserver \
                    -verify_ip 172.20.0.1 \
                    -CAfile "$BASE/node-exporter-tls/ca.crt" \
                    "$FILE" >/dev/null 2>&1
                then
                    VALID=1
                fi
                ;;
            client)
                if cmp -s \
                    "$BASE/node-exporter-tls/ca.crt" \
                    "$BASE/prometheus-node-exporter-tls/ca.crt" &&
                    openssl verify \
                    -purpose sslclient \
                    -CAfile "$BASE/prometheus-node-exporter-tls/ca.crt" \
                    "$FILE" >/dev/null 2>&1
                then
                    VALID=1
                fi
                ;;
        esac
    else
        SUCCESS=0
    fi

    printf 'labmanager_tls_certificate_valid{certificate="%s"} %s\n' \
        "$NAME" "$VALID" >> "$TEMP_FILE"
}

collect_certificate ca \
    "$BASE/node-exporter-tls/ca.crt"

collect_certificate server \
    "$BASE/node-exporter-tls/server.crt"

collect_certificate client \
    "$BASE/prometheus-node-exporter-tls/client.crt"

printf 'labmanager_tls_check_success %s\n' \
    "$SUCCESS" >> "$TEMP_FILE"

printf 'labmanager_tls_check_timestamp_seconds %s\n' \
    "$NOW" >> "$TEMP_FILE"

chmod 644 "$TEMP_FILE"

mv -f -- "$TEMP_FILE" \
    "$METRICS_DIR/labmanager_tls.prom"

if [[ "$SUCCESS" != 1 ]]; then
    echo "Certificate collection failed" >&2
    exit 1
fi

echo "Certificate metrics collected successfully"
