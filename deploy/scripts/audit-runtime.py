"""Read-only inventory. Run a reviewed copy using /usr/bin/python3 -I -B."""
import argparse
import ipaddress
import json
from pathlib import Path
import re
import subprocess
import sys

CONTAINERS = (
    "labmanager-api", "postgres-db", "labmanager-redis", "prometheus",
    "grafana", "node-exporter", "labmanager-alertmanager", "uptime-kuma",
    "portainer",
)
# Never request Config.Env, commands, health logs or labels.
FIELDS = (
    "Image", "State.Pid", "HostConfig.ReadonlyRootfs", "HostConfig.Privileged",
    "HostConfig.Memory", "HostConfig.NanoCpus", "HostConfig.PidsLimit",
    "HostConfig.CapDrop", "NetworkSettings.Ports",
    "Mounts", "NetworkSettings.Networks",
)
TEMPLATE = "\t".join("{{json ." + name + "}}" for name in FIELDS)
SQL = """
BEGIN READ ONLY;
SET LOCAL search_path = pg_catalog;
SET LOCAL statement_timeout = '5s';
SET LOCAL lock_timeout = '1s';
SELECT json_build_object(
    'ssl_on', current_setting('ssl')::boolean,
    'min_tls', current_setting('ssl_min_protocol_version'),
    'default_ciphers', (SELECT setting=boot_val FROM pg_settings WHERE name='ssl_ciphers'),
    'hba_errors', count(*) FILTER (WHERE error IS NOT NULL),
    'local_trust', count(*) FILTER (WHERE type='local' AND auth_method='trust'),
    'tcp_trust', count(*) FILTER (WHERE type LIKE 'host%' AND auth_method='trust'),
    'plaintext_capable', count(*) FILTER (
        WHERE type IN ('host','hostnossl') AND auth_method <> 'reject'),
    'unrestricted_source', count(*) FILTER (
        WHERE type LIKE 'host%' AND auth_method <> 'reject'
        AND (address='all' OR netmask IN ('0.0.0.0','::'))),
    'all_databases_and_users', count(*) FILTER (
        WHERE auth_method <> 'reject' AND 'all'=ANY(database) AND 'all'=ANY(user_name)),
    'tls_clients', (SELECT count(*) FROM pg_stat_ssl WHERE ssl),
    'plaintext_tcp_clients', (SELECT count(*) FROM pg_stat_activity a
        JOIN pg_stat_ssl s USING (pid) WHERE a.client_addr IS NOT NULL AND NOT s.ssl
        AND a.backend_type='client backend')
) FROM pg_hba_file_rules;
ROLLBACK;
"""


def docker(*args):
    return subprocess.run(
        ["/usr/bin/docker", *args], stdin=subprocess.DEVNULL,
        env={"PATH": "/usr/sbin:/usr/bin:/sbin:/bin", "HOME": "/root"},
        check=True, text=True, capture_output=True, timeout=12,
    ).stdout.strip()


def safe_summary(raw, status):
    fields = dict(zip(FIELDS, map(json.loads, raw.split("\t")), strict=True))
    image = fields["Image"]
    if not re.fullmatch("sha256:[0-9a-f]{64}", image):
        raise ValueError("Unknown image format")
    ports = set()
    for bindings in (fields["NetworkSettings.Ports"] or {}).values():
        for entry in bindings or []:
            address = ipaddress.ip_address(entry["HostIp"] or "0.0.0.0")
            scope = "local" if address.is_loopback else "any" if address.is_unspecified else "bound"
            ports.add(f"{int(entry['HostPort'])}/{scope}")
    return {
        "image_id": image[7:],
        "effective_uid": int(status["Uid"].split()[1]),
        "effective_caps": int(status["CapEff"], 16).bit_count(),
        "readonly": bool(fields["HostConfig.ReadonlyRootfs"]),
        "privileged": bool(fields["HostConfig.Privileged"]),
        "no_new_privileges": bool(int(status["NoNewPrivs"])),
        "drop_all": "ALL" in (fields["HostConfig.CapDrop"] or []),
        "memory_mib": int(fields["HostConfig.Memory"]) // 1048576,
        "cpus": int(fields["HostConfig.NanoCpus"]) / 1e9,
        "pids_limit": int(fields["HostConfig.PidsLimit"] or 0),
        "writable_mounts": sum(bool(m["RW"]) for m in fields["Mounts"]),
        "docker_socket": any(m["Source"].endswith("/docker.sock") for m in fields["Mounts"]),
        "networks": len(fields["NetworkSettings.Networks"] or {}),
        "published": sorted(ports),
    }


def inventory(name):
    raw = docker("inspect", "--type", "container", "--format", TEMPLATE, name)
    pid = int(raw.split("\t")[1])
    if pid < 1:
        raise ValueError("Stopped")
    status = dict(line.split(":", 1) for line in Path(f"/proc/{pid}/status").read_text().splitlines()
                  if ":" in line)
    return safe_summary(raw, status)


def database(role):
    result = json.loads(docker(
        "exec", "--user", "postgres", "postgres-db", "psql", "-X", "-w",
        "-h", "/var/run/postgresql", "-U", role, "-d", "labmanager",
        "-qAt", "-v", "ON_ERROR_STOP=1", "-c", SQL,
    ))
    keys = set(re.findall(r"^    '([a-z_]+)',", SQL, re.MULTILINE))
    if set(result) != keys or not all(
        type(v) in (bool, int) if k != "min_tls" else v in ("TLSv1", "TLSv1.1", "TLSv1.2", "TLSv1.3")
        for k, v in result.items()
    ):
        raise ValueError("Unexpected report")
    return result


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--db-role", help="Existing HBA auditor role for one passwordless local query")
    parser.add_argument("--db-only", action="store_true")
    args = parser.parse_args()
    if args.db_only and not args.db_role:
        parser.error("--db-only requires --db-role")
    if args.db_role and not re.fullmatch("[a-zA-Z_][a-zA-Z0-9_]{0,62}", args.db_role):
        parser.error("Invalid role")
    tasks = [] if args.db_only else [(n, inventory, n) for n in CONTAINERS]
    if args.db_role:
        tasks.append(("database", database, args.db_role))
    failed = False
    for label, read, target in tasks:
        try:
            print(label, json.dumps(read(target), separators=(",", ":")))
        except (OSError, subprocess.SubprocessError, KeyError, ValueError, TypeError, IndexError):
            print(label, "unverified", file=sys.stderr)
            failed = True
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
