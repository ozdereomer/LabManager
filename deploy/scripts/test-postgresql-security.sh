#!/usr/bin/env bash
# Sourced by the isolated integration runner, after the synthetic row is committed.
set -Eeuo pipefail
trap 'echo "::error::Isolated database security check failed at line $LINENO" >&2' ERR
umask 077
[[ "${BASH_SOURCE[0]}" != "$0" ]]
[[ "$EUID" -ne 0 && "$POSTGRES_CREATED" = 1 && "$NETWORK_CREATED" = 1 ]]
[[ "$RUN_ID" =~ ^[0-9]+-[0-9]+$ ]]
[[ "$POSTGRES_CONTAINER" = "labmanager-postgres-ci-$RUN_ID" ]]
[[ "$NETWORK" = "labmanager-postgres-ci-$RUN_ID" ]]
[[ "$TEST_DB" = labmanager_integration_test && "$TEST_USER" = labmanager_test ]]
test "$(docker network inspect "$NETWORK" --format '{{.Internal}}')" = true
test "$(docker inspect "$POSTGRES_CONTAINER" --format '{{.HostConfig.NetworkMode}}')" = "$NETWORK"
test "$(docker inspect "$POSTGRES_CONTAINER" --format '{{index .HostConfig.Tmpfs "/var/lib/postgresql/data"}}')" != ""
SUBNET="$(docker network inspect "$NETWORK" --format '{{(index .IPAM.Config 0).Subnet}}')"
[[ "$SUBNET" =~ ^[0-9.]+/[0-9]+$ ]]

fixture_exec() {
    docker exec -i --user postgres "$POSTGRES_CONTAINER" "$@"
}

fixture_sql() {
    fixture_exec env PGPASSFILE=/run/labmanager-backup/owner.pgpass \
        psql -X -w -qAt -v ON_ERROR_STOP=1 -U "$TEST_USER" -d "$TEST_DB" "$@"
}

test "$(fixture_sql -c 'SHOW data_directory')" = /var/lib/postgresql/data/pgdata
test "$(fixture_sql -c 'SELECT current_database()')" = "$TEST_DB"
TLS_DIR="$RESTORE_DIR/tls"
mkdir -m 700 "$TLS_DIR"
openssl req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=fixture-ca \
    -addext basicConstraints=critical,CA:TRUE -keyout "$TLS_DIR/ca.key" \
    -out "$TLS_DIR/ca.crt" 2>/dev/null
openssl req -new -newkey rsa:2048 -nodes -subj /CN=labmanager-postgres-test \
    -keyout "$TLS_DIR/server.key" -out "$TLS_DIR/server.csr" 2>/dev/null
printf '%s\n' 'subjectAltName=DNS:labmanager-postgres-test' 'extendedKeyUsage=serverAuth' > "$TLS_DIR/ext"
openssl x509 -req -in "$TLS_DIR/server.csr" -CA "$TLS_DIR/ca.crt" -CAkey "$TLS_DIR/ca.key" \
    -set_serial 1 -days 1 -extfile "$TLS_DIR/ext" -out "$TLS_DIR/server.crt"
chmod 644 "$TLS_DIR/ca.crt"
for cert in server.key server.crt; do
    fixture_exec sh -eu -c 'umask 077; cat > "$PGDATA/$1"' sh "$cert" < "$TLS_DIR/$cert"
done

fixture_sql <<'SQL'
CREATE ROLE labmanager_backup LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS;
GRANT USAGE ON SCHEMA public TO labmanager_backup;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO labmanager_backup;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA public TO labmanager_backup;
ALTER SYSTEM SET ssl = 'on';
ALTER SYSTEM SET ssl_min_protocol_version = 'TLSv1.2';
SQL
fixture_exec sh -eu <<'SH'
umask 077
cd /run/labmanager-backup
secret="$(od -An -N32 -tx1 /dev/urandom | tr -d ' \n')"
test "${#secret}" -eq 64
printf '%s\n%s\n' "$secret" "$secret" | psql -X -w -v ON_ERROR_STOP=1 \
    -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c '\password labmanager_backup'
printf 'localhost:5432:%s:labmanager_backup:%s\n' "$POSTGRES_DB" "$secret" > pgpass
printf 'localhost:5432:%s:%s:%s\n' "$POSTGRES_DB" "$POSTGRES_USER" "$POSTGRES_PASSWORD" > owner.pgpass
SH

backup_fixture() {
    bash deploy/scripts/backup-database.sh --isolated-test "$POSTGRES_CONTAINER" "$RESTORE_DIR"
}

expect_backup_failure() {
    if backup_fixture > "$RESTORE_DIR/negative.log" 2>&1; then
        echo "Unexpected backup success ($1)" >&2
        exit 1
    fi
    test -z "$(find "$RESTORE_DIR" -maxdepth 1 -type d -name 'labmanager-*' -print -quit)"
    echo "PASS: rejected $1"
}

expect_backup_failure trust
fixture_exec sh -eu -c 'cat > "$PGDATA/pg_hba.conf"' <<HBA
local $TEST_DB labmanager_backup scram-sha-256
local $TEST_DB $TEST_USER scram-sha-256
hostssl $TEST_DB $TEST_USER $SUBNET scram-sha-256
host all all 0.0.0.0/0 reject
host all all ::/0 reject
HBA
test "$(fixture_sql -c 'SELECT pg_reload_conf()')" = t
for _ in {1..20}; do
    [[ "$(fixture_sql -c 'SHOW ssl')" = on ]] && break
    sleep 1
done
test "$(fixture_sql -c 'SHOW ssl')" = on
test "$(fixture_sql -c 'SELECT count(*) FROM pg_hba_file_rules WHERE error IS NOT NULL')" = 0
test "$(fixture_sql -c "SELECT has_table_privilege('labmanager_backup','public.users','UPDATE')")" = f

fixture_exec sh -eu -c 'cd /run/labmanager-backup; mv pgpass original'
expect_backup_failure missing-passfile
fixture_exec sh -eu -c 'cd /run/labmanager-backup; umask 077; printf "*:*:*:*:invalid\n" > pgpass'
expect_backup_failure wrong-password
fixture_exec sh -eu -c 'cd /run/labmanager-backup; mv original pgpass; chmod 644 pgpass'
expect_backup_failure broad-permissions
fixture_exec chmod 600 /run/labmanager-backup/pgpass

docker run --rm -i --pull never --network "$NETWORK" --read-only --cap-drop ALL \
    --security-opt no-new-privileges --tmpfs /tmp:rw,nosuid,nodev,size=32m \
    -v "$TLS_DIR/ca.crt:/tmp-fixture-ca.crt:ro" \
    -e LABMANAGER_DB_TLS_CA=/tmp-fixture-ca.crt -e DATABASE_URL="$TEST_URL" \
    "$TEST_IMAGE" python - <<'PY'
import os
import socket
import subprocess
import sys
import psycopg
from sqlalchemy.engine import make_url
from app.database import engine
from app.database_tls import tls_connect_args

url = make_url(os.environ['DATABASE_URL'])
dsn = url.set(drivername='postgresql').render_as_string(hide_password=False)
args = tls_connect_args(url)
with engine.connect() as conn:
    assert conn.exec_driver_sql("SELECT ssl FROM pg_stat_ssl WHERE pid=pg_backend_pid()").scalar_one()
for protocol in ['TLSv1.2', 'TLSv1.3']:
    policy = dict(args, ssl_min_protocol_version=protocol, ssl_max_protocol_version=protocol)
    with psycopg.connect(dsn, **policy) as conn:
        assert conn.pgconn.ssl_in_use
        assert conn.execute('SELECT version FROM pg_stat_ssl WHERE pid=pg_backend_pid()').fetchone()[0] == protocol
for label, options in [
    ('plaintext', dict(sslmode='disable', gssencmode='disable')),
    ('wrong hostname', dict(args, host='wrong-host.invalid', hostaddr=socket.gethostbyname(url.host))),
    ('untrusted certificate', dict(args, sslrootcert='/etc/ssl/certs/ca-certificates.crt')),
]:
    try:
        psycopg.connect(dsn, connect_timeout=5, **options).close()
    except psycopg.OperationalError:
        print('PASS: rejected',label)
    else:
        raise SystemExit('Unexpected TLS policy success')
result = subprocess.run([sys.executable, '-m', 'alembic', 'current'],capture_output=True,timeout=30)
assert result.returncode == 0 and b'a71c92e4b605' in result.stdout
print('PASS: TLS 1.2/1.3, channel binding, SQLAlchemy and Alembic current')
PY
backup_fixture
trap - ERR
