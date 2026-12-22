import json
from pathlib import Path
import runpy
import unittest
from unittest.mock import patch

audit = runpy.run_path(str(Path(__file__).parents[1] / "scripts/audit-runtime.py"))


class RuntimeReports(unittest.TestCase):
    def setUp(self):
        self.fields = dict.fromkeys(audit["FIELDS"])
        self.fields.update({
            "Image": "sha256:" + "b" * 64,
            "HostConfig.Memory": 536870912, "HostConfig.NanoCpus": 2000000000,
            "HostConfig.CapDrop": ["ALL"], "HostConfig.ReadonlyRootfs": True,
            "Mounts": [{"Source": "/private/example", "RW": True}],
            "NetworkSettings.Networks": {"hidden": {}},
            "NetworkSettings.Ports": {"8000/tcp": [
                {"HostIp": "127.0.0.1", "HostPort": "8001"},
                {"HostIp": "::", "HostPort": "9001"}]},
        })
        self.status = {"Uid": "0 999 999 999", "CapEff": "00", "NoNewPrivs": "1"}

    def summary(self):
        return audit["safe_summary"]("\t".join(map(json.dumps, self.fields.values())), self.status)

    def test_counts_and_scopes(self):
        result = self.summary()
        self.assertEqual(result["published"], ["8001/local", "9001/any"])
        self.assertEqual(result["memory_mib"], 512)
        self.assertEqual(result["effective_uid"], 999)
        self.assertEqual(result["effective_caps"], 0)
        self.assertTrue(result["drop_all"] and result["no_new_privileges"])
        self.assertNotIn("hidden", str(result))
        self.assertNotIn("private", str(result))

    def test_socket_even_readonly(self):
        self.fields["Mounts"] = [{"Source": "/var/run/docker.sock", "RW": False}]
        self.assertTrue(self.summary()["docker_socket"])

    def test_reject_unexpected_image(self):
        self.fields["Image"] = "not-an-id"
        self.assertRaises(ValueError, self.summary)

    def test_db_result_must_match_schema(self):
        with patch.dict(audit["database"].__globals__, {"docker": lambda *_: '{"unexpected": 1}'}):
            self.assertRaises(ValueError, audit["database"], "auditor")
