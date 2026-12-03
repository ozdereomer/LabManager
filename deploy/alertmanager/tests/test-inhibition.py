#!/usr/bin/env python3

import json
import subprocess
import sys
import time
from datetime import datetime, timedelta, timezone


CONTAINER = sys.argv[1]
BASE_URL = "http://" + "127.0.0.1:9093/api/v2/alerts"

PASSED = 0


def api_request(payload=None):
    command = [
        "docker", "exec", CONTAINER,
        "wget", "-q", "-O", "-"
    ]

    if payload is not None:
        command.extend([
            "--header=Content-Type: application/json",
            "--post-data=" + json.dumps(payload),
        ])

    command.append(BASE_URL)

    result = subprocess.run(
        command,
        check=True,
        capture_output=True,
        text=True,
        timeout=15,
    )

    if payload is None:
        return json.loads(result.stdout)


def make_alert(
    name,
    severity,
    instance,
    scenario,
    **extra,
):
    now = datetime.now(timezone.utc)

    labels = {
        "alertname": name,
        "severity": severity,
        "component": "infrastructure",
        "job": "node-exporter",
        "instance": instance,
        "test_scenario": scenario,
        **extra,
    }

    return {
        "labels": labels,
        "annotations": {
            "summary": "Synthetic inhibition test"
        },
        "startsAt": (
            now - timedelta(seconds=5)
        ).isoformat(),
        "endsAt": (
            now + timedelta(minutes=10)
        ).isoformat(),
    }


def publish(*alerts):
    api_request(list(alerts))


def resolve(alert):
    resolved = {
        **alert,
        "endsAt": datetime.now(
            timezone.utc
        ).isoformat(),
    }

    publish(resolved)


def expect_state(
    description,
    alert,
    inhibited,
):
    global PASSED

    deadline = time.monotonic() + 30
    stable = 0
    last_state = None

    while time.monotonic() < deadline:
        alerts = api_request()

        matching = [
            item for item in alerts
            if item["labels"] == alert["labels"]
        ]

        if len(matching) == 1:
            status = matching[0]["status"]

            last_state = status

            actual = bool(
                status.get("inhibitedBy", [])
            )

            expected_state = (
                "suppressed" if inhibited
                else "active"
            )

            if (
                actual == inhibited
                and status["state"] == expected_state
            ):
                stable += 1

                if stable >= 3:
                    PASSED += 1
                    print(
                        f"PASS: {description}",
                        flush=True,
                    )
                    return
            else:
                stable = 0
        else:
            stable = 0

        time.sleep(1)

    raise AssertionError(
        f"{description}: expected inhibited="
        f"{inhibited}, actual={last_state}"
    )


def memory_alert(severity, instance, scenario):
    name = (
        "LabManagerCriticalMemoryUsage"
        if severity == "critical"
        else "LabManagerHighMemoryUsage"
    )

    return make_alert(
        name, severity, instance, scenario
    )


def disk_alert(
    severity,
    instance,
    scenario,
    device="/dev/test-root",
    mountpoint="/",
):
    name = (
        "LabManagerCriticalDiskSpace"
        if severity == "critical"
        else "LabManagerLowDiskSpace"
    )

    return make_alert(
        name,
        severity,
        instance,
        scenario,
        device=device,
        mountpoint=mountpoint,
        fstype="ext4",
    )


def main():
    print("--- MEMORY INHIBITION TESTS ---")

    warning = memory_alert(
        "warning", "memory-1:9100", "memory-1"
    )
    publish(warning)

    expect_state(
        "Memory warning alone remains active",
        warning, False,
    )

    critical = memory_alert(
        "critical", "memory-1:9100", "memory-1"
    )
    publish(critical)

    expect_state(
        "Critical memory inhibits same instance",
        warning, True,
    )

    other_warning = memory_alert(
        "warning", "memory-2:9100", "memory-2"
    )
    publish(other_warning)

    expect_state(
        "Critical memory does not inhibit other instance",
        other_warning, False,
    )

    resolve(critical)

    expect_state(
        "Resolved critical memory releases warning",
        warning, False,
    )

    print("--- DISK INHIBITION TESTS ---")

    warning = disk_alert(
        "warning", "disk-1:9100", "disk-1"
    )
    publish(warning)

    expect_state(
        "Disk warning alone remains active",
        warning, False,
    )

    critical = disk_alert(
        "critical", "disk-1:9100", "disk-1"
    )
    publish(critical)

    expect_state(
        "Critical disk inhibits same filesystem",
        warning, True,
    )

    other_disk = disk_alert(
        "warning",
        "disk-1:9100",
        "disk-2",
        device="/dev/test-boot",
        mountpoint="/boot",
    )
    publish(other_disk)

    expect_state(
        "Critical disk does not inhibit other filesystem",
        other_disk, False,
    )

    other_host = disk_alert(
        "warning", "disk-2:9100", "disk-3"
    )
    publish(other_host)

    expect_state(
        "Critical disk does not inhibit other instance",
        other_host, False,
    )

    resolve(critical)

    expect_state(
        "Resolved critical disk releases warning",
        warning, False,
    )

    print("--- UNRELATED ALERT TEST ---")

    unrelated = make_alert(
        "LabManagerNodeExporterDown",
        "critical",
        "disk-1:9100",
        "unrelated",
    )
    publish(unrelated)

    expect_state(
        "Unrelated critical alert does not inhibit warning",
        warning, False,
    )

    if PASSED != 10:
        raise AssertionError(
            f"Unexpected test count: {PASSED}"
        )

    print()
    print(f"PASS: All {PASSED} inhibition tests")


if __name__ == "__main__":
    main()
