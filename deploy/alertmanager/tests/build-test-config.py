#!/usr/bin/env python3

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "alertmanager.yml"

content = SOURCE.read_text()

pattern = re.compile(
    r"^inhibit_rules:\n.*?(?=^[a-zA-Z_][a-zA-Z0-9_]*:|\Z)",
    re.MULTILINE | re.DOTALL,
)

matches = pattern.findall(content)

if len(matches) != 1:
    raise SystemExit(
        "ERROR: Expected exactly one inhibition section"
    )

inhibition = matches[0].strip()

configuration = (
    "global:\n"
    "  resolve_timeout: 5m\n\n"
    "route:\n"
    "  receiver: test-null\n"
    "  group_by: ['alertname']\n"
    "  group_wait: 1s\n"
    "  group_interval: 1s\n"
    "  repeat_interval: 1h\n\n"
    + inhibition
    + "\n\n"
    "receivers:\n"
    "  - name: test-null\n"
)

if "smtp_" in configuration or "email_configs:" in configuration:
    raise SystemExit(
        "ERROR: Unexpected SMTP configuration"
    )

sys.stdout.write(configuration)
