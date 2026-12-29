#!/usr/bin/env python3
"""Unit tests for the Navi EC battery charge helper config logic (no hardware)."""
import importlib.util
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
HELPER = ROOT / "arch-navi/overlay/files/usr/local/lib/navi-battery/ec_charge.py"
spec = importlib.util.spec_from_file_location("ec_charge", HELPER)
ec = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ec)


class ConfigTests(unittest.TestCase):
    def test_missing_config_defaults(self):
        with tempfile.TemporaryDirectory() as td:
            cfg = ec.read_config(Path(td) / "missing.conf")
            self.assertEqual(cfg, {"ENABLED": True, "LOWER": 78, "UPPER": 82})

    def test_read_config_parses_and_validates(self):
        with tempfile.TemporaryDirectory() as td:
            path = Path(td) / "battery.conf"
            path.write_text("# comment\nENABLED=no\nLOWER=60\nUPPER=80\n")
            self.assertEqual(ec.read_config(path),
                             {"ENABLED": False, "LOWER": 60, "UPPER": 80})
            for bad in ("LOWER=90\nUPPER=80\n", "LOWER=foo\nUPPER=80\n",
                        "ENABLED=maybe\n", "UNKNOWN=1\n", "noequals\n"):
                path.write_text(bad)
                with self.assertRaises(ValueError, msg=bad):
                    ec.read_config(path)

    def test_write_config_roundtrip_and_atomic_mode(self):
        with tempfile.TemporaryDirectory() as td:
            path = Path(td) / "battery-charge-limit.conf"
            ec.write_config(path, True, 78, 82)
            self.assertEqual(ec.read_config(path),
                             {"ENABLED": True, "LOWER": 78, "UPPER": 82})
            self.assertEqual(path.stat().st_mode & 0o777, 0o644)
            ec.write_config(path, False, 50, 60)
            self.assertEqual(ec.read_config(path),
                             {"ENABLED": False, "LOWER": 50, "UPPER": 60})
            leftovers = list(Path(td).glob(".battery-charge-limit.*"))
            self.assertEqual(leftovers, [])

    def test_write_config_rejects_invalid_thresholds(self):
        with tempfile.TemporaryDirectory() as td:
            path = Path(td) / "battery.conf"
            for lower, upper in ((80, 70), (-1, 80), (0, 101)):
                with self.assertRaises(ValueError):
                    ec.write_config(path, True, lower, upper)
            self.assertFalse(path.exists())

    def test_status_json_shape(self):
        with tempfile.TemporaryDirectory() as td:
            path = Path(td) / "battery.conf"
            ec.write_config(path, True, 75, 85)
            payload = ec.status_json((0, 75, 85, 0, 0), path)
            self.assertEqual(payload["ec"]["mode_name"], "NORMAL")
            self.assertEqual(payload["ec"]["lower"], 75)
            self.assertEqual(payload["ec"]["upper"], 85)
            self.assertEqual(payload["config"],
                             {"ENABLED": True, "LOWER": 75, "UPPER": 85})
            self.assertIn("battery", payload)
            self.assertIn("ac", payload["battery"])
            json.dumps(payload)


class CliTests(unittest.TestCase):
    def test_configure_no_apply_writes_config(self):
        with tempfile.TemporaryDirectory() as td:
            path = Path(td) / "battery.conf"
            res = subprocess.run(
                [sys.executable, str(HELPER), "configure",
                 "--enabled", "1", "--lower", "70", "--upper", "80",
                 "--config", str(path), "--no-apply"],
                capture_output=True, text=True, check=False)
            self.assertEqual(res.returncode, 0, res.stderr)
            self.assertEqual(ec.read_config(path),
                             {"ENABLED": True, "LOWER": 70, "UPPER": 80})
            self.assertIn("ENABLED=1", res.stdout)

    def test_configure_rejects_inverted_range(self):
        with tempfile.TemporaryDirectory() as td:
            path = Path(td) / "battery.conf"
            res = subprocess.run(
                [sys.executable, str(HELPER), "configure",
                 "--lower", "85", "--upper", "75",
                 "--config", str(path), "--no-apply"],
                capture_output=True, text=True, check=False)
            self.assertNotEqual(res.returncode, 0)
            self.assertFalse(path.exists())


if __name__ == "__main__":
    unittest.main()
