"""Connection policy shared by the API and online Alembic commands."""

import os
import re
from pathlib import Path

from sqlalchemy.engine import make_url


def tls_connect_args(database_url):
    ca = os.getenv("LABMANAGER_DB_TLS_CA")
    if ca is None:
        # Existing deployments and isolated SQLite tests have no TLS overlay.
        return {}

    if not Path(ca).is_absolute() or not Path(ca).is_file():
        raise RuntimeError("Database TLS requires an absolute CA file path")

    url = make_url(database_url)
    if (
        url.drivername != "postgresql+psycopg"
        or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9.-]*", url.host or "")
        or url.query
    ):
        raise RuntimeError("Database TLS requires a single TCP host and no URL options")

    return {
        "sslmode": "verify-full",
        "sslrootcert": ca,
        "ssl_min_protocol_version": "TLSv1.2",
        "channel_binding": "require",
        "gssencmode": "disable",
    }
