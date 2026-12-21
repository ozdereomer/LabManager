import pytest

from app.database_tls import tls_connect_args


URL = "postgresql+psycopg://postgres-db:5432/labmanager"


def test_no_overlay(monkeypatch):
    monkeypatch.delenv("LABMANAGER_DB_TLS_CA", raising=False)
    assert tls_connect_args("sqlite://") == {}


def test_strict_connection(monkeypatch):
    monkeypatch.setenv("LABMANAGER_DB_TLS_CA", __file__)
    assert tls_connect_args(URL) == {
        "sslmode": "verify-full",
        "sslrootcert": __file__,
        "ssl_min_protocol_version": "TLSv1.2",
        "channel_binding": "require",
        "gssencmode": "disable",
    }


@pytest.mark.parametrize("path", ["", "ca.crt", "/missing/ca.pem", "/"])
def test_invalid_ca(monkeypatch, path):
    monkeypatch.setenv("LABMANAGER_DB_TLS_CA", path)
    with pytest.raises(RuntimeError, match="absolute CA"):
        tls_connect_args(URL)


@pytest.mark.parametrize("url", [
    "sqlite://",
    "postgresql+psycopg:///labmanager",
    "postgresql+psycopg://host1,host2/db",
    URL + "?sslmode=disable",
    URL + "?host=/tmp",
    URL + "?channel_binding=disable",
])
def test_reject_alternate_transports(monkeypatch, url):
    monkeypatch.setenv("LABMANAGER_DB_TLS_CA", __file__)
    with pytest.raises(RuntimeError, match="single TCP host"):
        tls_connect_args(url)
