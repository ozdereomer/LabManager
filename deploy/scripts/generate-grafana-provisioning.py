#!/usr/bin/env python3

import argparse
import json
import re
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1] / "grafana"

DASHBOARDS = {
    "labmanager-dashboard.json": (
        "labmanager-observability", 10, 21
    ),
    "labmanager-backup-dashboard.json": (
        "labmanager-backup-recovery", 9, 18
    ),
}

PROVIDER = """apiVersion: 1

providers:
  - name: LabManager
    orgId: 1
    folder: LabManager
    type: file
    disableDeletion: true
    updateIntervalSeconds: 30
    allowUiUpdates: false
    options:
      path: /var/lib/labmanager-dashboards
"""


def replace_datasource(value, uid):
    count = 0

    if isinstance(value, dict):
        if (
            value.get("type") == "prometheus"
            and value.get("uid") == "${DS_PROMETHEUS}"
        ):
            value["uid"] = uid
            count += 1

        for item in value.values():
            count += replace_datasource(item, uid)

    elif isinstance(value, list):
        for item in value:
            count += replace_datasource(item, uid)

    return count


def main():
    parser = argparse.ArgumentParser(
        description="Generate LabManager Grafana provisioning files"
    )

    parser.add_argument("--datasource-uid", required=True)
    parser.add_argument("--output-dir", required=True, type=Path)

    args = parser.parse_args()

    if not re.fullmatch(
        r"[A-Za-z0-9_-]{1,40}", args.datasource_uid
    ):
        parser.error("Invalid Prometheus data source UID")

    output = args.output_dir.resolve()

    if output.exists():
        parser.error("Output directory must not already exist")

    generated = {}

    for filename, expected in DASHBOARDS.items():
        expected_uid, expected_panels, expected_refs = expected

        dashboard = json.loads(
            (ROOT / filename).read_text()
        )

        dashboard = dashboard.get("dashboard", dashboard)

        if dashboard.get("uid") != expected_uid:
            raise ValueError(f"Unexpected dashboard UID: {filename}")

        if len(dashboard.get("panels", [])) != expected_panels:
            raise ValueError(f"Unexpected panel count: {filename}")

        references = replace_datasource(
            dashboard, args.datasource_uid
        )

        if references != expected_refs:
            raise ValueError(
                f"Unexpected data source reference count: {filename}"
            )

        dashboard.pop("__inputs", None)
        dashboard.pop("__requires", None)
        dashboard["id"] = None

        content = json.dumps(
            dashboard,
            indent=2,
            ensure_ascii=False
        )

        if "${DS_PROMETHEUS}" in content:
            raise ValueError(
                f"Unresolved data source reference: {filename}"
            )

        generated[filename] = content

        print(
            f"{expected_uid}: "
            f"{expected_panels} panels, "
            f"{references} references"
        )

    output.mkdir(parents=True, exist_ok=False)

    providers = output / "providers"
    dashboards = output / "dashboards"

    providers.mkdir()
    dashboards.mkdir()

    (providers / "labmanager.yaml").write_text(PROVIDER)

    for filename, content in generated.items():
        (dashboards / filename).write_text(content + chr(10))

    print(f"Output directory: {output}")
    print("PASS: Grafana provisioning files generated")


if __name__ == "__main__":
    main()
