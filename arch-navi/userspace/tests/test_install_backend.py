#!/usr/bin/env python3
"""Unit tests for the Navi live installer backend (no hardware/root needed)."""
import glob as real_glob
import hashlib
import importlib.util
import io
import json
import os
import subprocess
import sys
import tempfile
import types
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[3]
BACKEND = ROOT / "arch-navi/installer/install-backend.py"
spec = importlib.util.spec_from_file_location("install_backend", BACKEND)
ib = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ib)


def dev(name, path, dtype, **kw):
    d = {"name": name, "path": path, "type": dtype}
    d.update(kw)
    return d


def internal_devices(state_fstype="ext4", state_label=None, state_mount=None,
                     tran=None):
    return [
        dev("sda", "/dev/sda", "disk", tran=tran, size=255944818688),
        dev("sda1", "/dev/sda1", "part", partlabel="STATE",
            fstype=state_fstype, label=state_label, mountpoint=state_mount),
        dev("sda2", "/dev/sda2", "part", partlabel="KERN-A", mountpoint=None),
        dev("sda3", "/dev/sda3", "part", partlabel="ROOT-A", fstype="ext4",
            label="ROOT-A", mountpoint=None),
        dev("sda4", "/dev/sda4", "part", partlabel="KERN-B", mountpoint=None),
        dev("sda5", "/dev/sda5", "part", partlabel="ROOT-B", fstype="ext4",
            label="ROOT-B", mountpoint=None),
    ]


class HelperTests(unittest.TestCase):
    def test_run_returns_text(self):
        cp = ib.run(["/bin/sh", "-c", "printf out; printf err >&2"])
        self.assertIsInstance(cp.stdout, str)
        self.assertIsInstance(cp.stderr, str)
        self.assertEqual((cp.stdout, cp.stderr), ("out", "err"))

    def test_run_raises_with_text_error(self):
        with self.assertRaises(ib.InstallError) as cm:
            ib.run(["/bin/sh", "-c", "printf boom >&2; exit 3"])
        self.assertIn("boom", str(cm.exception))

    def test_backup_internal_writes_sfdisk_and_dd_copies(self):
        with tempfile.TemporaryDirectory() as td:
            td = Path(td)
            src_a = td / "ka"
            src_b = td / "kb"
            src_a.write_bytes(b"A" * 5000)
            src_b.write_bytes(b"B" * 7000)
            out = td / "backup"
            calls = []

            def fake_run(cmd, **kw):
                calls.append(cmd)
                if cmd[0] == "sfdisk":
                    return types.SimpleNamespace(stdout="label: gpt\n",
                                                 stderr="PMBR warning\n", returncode=0)
                if cmd[0] == "dd":
                    kind = cmd[1][3:]
                    src = cmd[1][2:].split("=", 1)[1]
                    dst = cmd[2][2:].split("=", 1)[1]
                    if kind == "if":
                        pass
                    Path(dst).write_bytes(Path(src).read_bytes())
                    return types.SimpleNamespace(stdout="", stderr="", returncode=0)
                raise AssertionError(cmd)

            with mock.patch.object(ib, "run", side_effect=fake_run):
                ib.backup_internal("/dev/sda", [str(src_a), str(src_b)], str(out))
            self.assertIn("PMBR warning", (out / "internal-sfdisk.txt").read_text())
            self.assertEqual((out / "ka.bin").read_bytes(), b"A" * 5000)
            self.assertEqual((out / "kb.bin").read_bytes(), b"B" * 7000)

    def test_hash_file_detects_short_read(self):
        with tempfile.TemporaryDirectory() as td:
            p = Path(td) / "f"
            p.write_bytes(b"abc")
            with self.assertRaises(ib.InstallError):
                ib.sha256_file(str(p), 10)


class DetectionTests(unittest.TestCase):
    def test_find_internal_disk_stock_chromeos(self):
        devs = internal_devices("ext4")
        devs += [dev("sdb", "/dev/sdb", "disk", tran="usb", size=128_000_000_000),
                 dev("sdb1", "/dev/sdb4", "part", label="rootpart")]
        disk, state, ka, kb = ib.find_internal_disk(devs)
        self.assertEqual(disk["name"], "sda")
        self.assertEqual(state["name"], "sda1")
        self.assertEqual(ka["name"], "sda2")
        self.assertEqual(kb["name"], "sda4")

    def test_find_internal_disk_rejects_mounted(self):
        devs = internal_devices("btrfs", "navi-root", state_mount="/")
        with self.assertRaises(ib.InstallError):
            ib.find_internal_disk(devs)

    def test_detect_target_modes(self):
        cases = [
            (internal_devices("ext4"), "MODE=chromeos"),
            (internal_devices("btrfs", "navi-root"), "MODE=navi-linux"),
        ]
        for devs, expected in cases:
            buf = io.StringIO()
            with mock.patch.object(ib, "lsblk_devices", return_value=devs), \
                 mock.patch("sys.stdout", buf):
                ib.detect_target()
            self.assertIn(expected, buf.getvalue())


class WriteTests(unittest.TestCase):
    def test_write_target_root_small(self):
        with tempfile.TemporaryDirectory() as td:
            td = Path(td)
            data = os.urandom(10000)
            src = td / "src.btrfs"
            dst = td / "dst"
            src.write_bytes(data)
            dst.write_bytes(b"\xff" * 20000)
            sha = hashlib.sha256(data).hexdigest()
            buf = io.StringIO()
            with mock.patch("sys.stdout", buf):
                ib.write_target_root(str(dst), str(src), len(data), sha)
            self.assertEqual(dst.read_bytes()[:len(data)], data)
            self.assertIn("PROGRESS 50", buf.getvalue())
            self.assertIn("PROGRESS 57", buf.getvalue())
            with self.assertRaises(ib.InstallError):
                ib.write_target_root(str(dst), str(src), len(data), "0" * 64)

    def test_write_kernel_slots_small_kpart(self):
        with tempfile.TemporaryDirectory() as td:
            td = Path(td)
            kpart = b"K" * 12345
            sha = hashlib.sha256(kpart).hexdigest()
            slot = td / "kern"
            slot.write_bytes(b"")
            buf = io.StringIO()
            with mock.patch("sys.stdout", buf):
                ib.write_kernel_slots(kpart, sha, [str(slot)])
            self.assertEqual(slot.stat().st_size, 32 * 1024 * 1024)
            self.assertEqual(slot.read_bytes()[:len(kpart)], kpart)
            self.assertEqual(slot.read_bytes()[len(kpart):len(kpart) + 16],
                             b"\0" * 16)

    def test_set_kernel_attrs(self):
        calls = []

        def fake_run(cmd, **kw):
            calls.append(cmd)
            if cmd[0] == "sfdisk" and cmd[1] == "-d":
                text = ('/dev/sda2 : start=1, attrs="GUID:48,49,50,51,56"\n'
                        '/dev/sda4 : start=2, attrs="GUID:48,49,50,51,56"\n')
                return types.SimpleNamespace(stdout=text, stderr="", returncode=0)
            return types.SimpleNamespace(stdout="", stderr="", returncode=0)

        with mock.patch.object(ib, "run", side_effect=fake_run):
            ib.set_kernel_attrs("/dev/sda", [2, 4])
        self.assertTrue(any(c[:2] == ["sfdisk", "--part-attrs"] for c in calls))

    def test_set_kernel_attrs_detects_missing(self):
        def fake_run(cmd, **kw):
            if cmd[0] == "sfdisk" and cmd[1] == "-d":
                return types.SimpleNamespace(stdout="/dev/sda2 : attrs=\"\"\n",
                                             stderr="", returncode=0)
            return types.SimpleNamespace(stdout="", stderr="", returncode=0)

        with mock.patch.object(ib, "run", side_effect=fake_run):
            with self.assertRaises(ib.InstallError):
                ib.set_kernel_attrs("/dev/sda", [2])


class ConfigureTests(unittest.TestCase):
    def make_target(self, td):
        root = Path(td) / "target"
        (root / "etc/sudoers.d").mkdir(parents=True)
        (root / "etc/NetworkManager/system-connections").mkdir(parents=True)
        (root / "usr/share/zoneinfo/America").mkdir(parents=True)
        (root / "usr/share/zoneinfo/America/New_York").write_bytes(b"TZ")
        (root / "home/linux").mkdir(parents=True)
        (root / "home/linux/.bashrc").write_text("# bashrc\n")
        (root / "etc/passwd").write_text(
            "root:x:0:0::/root:/usr/bin/bash\n"
            "linux:x:1000:1000::/home/linux:/bin/bash\n")
        (root / "etc/group").write_text("root:x:0:\nlinux:x:1000:\nwheel:x:998:linux\n")
        (root / "etc/shadow").write_text(
            "root:!hash:1::::::\nlinux:!locked:1::::::\n")
        (root / "etc/sudoers.d/90-navi-dev").write_text("linux ALL=(ALL) NOPASSWD: ALL\n")
        (root / "etc/fstab").write_text("LABEL=old / ext4 defaults 0 0\n")
        (root / "etc/machine-id").write_text("oldmachineid\n")
        (root / "var/lib/sddm").mkdir(parents=True)
        (root / "var/lib/sddm/state").write_text("x")
        return root

    def test_configure_target_renames_user_and_sets_password(self):
        with tempfile.TemporaryDirectory() as td:
            root = self.make_target(td)
            calls = []

            def fake_chroot(mountpoint, args, input_data=None, check=True):
                calls.append((args, input_data))
                if args[:2] == ["/usr/bin/usermod", "-l"]:
                    new_user = args[2]
                    passwd = Path(mountpoint) / "etc/passwd"
                    passwd.write_text(passwd.read_text().replace(
                        "linux:x:1000:1000::/home/linux", f"{new_user}:x:1000:1000::/home/{new_user}"))
                    (Path(mountpoint) / "home/linux").rename(
                        Path(mountpoint) / f"home/{new_user}")
                    shadow = Path(mountpoint) / "etc/shadow"
                    shadow.write_text(shadow.read_text().replace(
                        "linux:!locked:", f"{new_user}:!locked:"))
                elif args[:2] == ["/usr/bin/chpasswd"]:
                    new_user = input_data.split(":", 1)[0]
                    shadow = Path(mountpoint) / "etc/shadow"
                    shadow.write_text(shadow.read_text().replace(
                        f"{new_user}:!locked:", f"{new_user}:!$6$newhash:"))
                elif args[:2] == ["/usr/bin/passwd", "-u"]:
                    shadow = Path(mountpoint) / "etc/shadow"
                    text = shadow.read_text().replace("!$6$newhash:", "$6$newhash:")
                    shadow.write_text(text)
                return types.SimpleNamespace(returncode=0, stdout="", stderr="")

            mounts = []
            def fake_run(cmd, **kw):
                if cmd[0] == "mount":
                    mounts.append(cmd)
                return types.SimpleNamespace(returncode=0, stdout="", stderr="")

            with mock.patch.object(ib, "chroot_cmd", side_effect=fake_chroot), \
                 mock.patch.object(ib, "run", side_effect=fake_run), \
                 mock.patch.object(ib, "glob", types.SimpleNamespace(
                     glob=lambda pat: [] if "NetworkManager" in pat else real_glob.glob(pat))):
                ib.configure_target(str(root), {
                    "hostname": "newnavi",
                    "timezone": "America/New_York",
                    "full_name": "Test User",
                }, "alice", "hunter2pass")

            self.assertEqual((root / "etc/hostname").read_text(), "newnavi\n")
            self.assertIn("newnavi", (root / "etc/hosts").read_text())
            self.assertEqual(os.readlink(root / "etc/localtime"),
                             "/usr/share/zoneinfo/America/New_York")
            self.assertIn("alice:x:1000:1000::/home/alice",
                          (root / "etc/passwd").read_text())
            self.assertTrue((root / "home/alice/.bashrc").exists())
            self.assertIn("alice:$6$newhash:", (root / "etc/shadow").read_text())
            self.assertEqual((root / "etc/sudoers.d/10-wheel").read_text(),
                             "%wheel ALL=(ALL:ALL) ALL\n")
            self.assertFalse((root / "etc/sudoers.d/90-navi-dev").exists())
            self.assertIn("LABEL=navi-root / btrfs", (root / "etc/fstab").read_text())
            self.assertEqual((root / "etc/machine-id").read_text(), "")
            self.assertFalse((root / "var/lib/sddm/state").exists())
            self.assertEqual(len([m for m in mounts if m[0] == "mount"]), 1)
            names = [c[0] for c in calls]
            self.assertIn(["/usr/bin/groupmod", "-n", "alice", "linux"], names)
            self.assertIn(["/usr/bin/passwd", "-u", "alice"], names)
            self.assertIn(["/usr/bin/passwd", "-l", "root"], names)

    def test_configure_target_rejects_target_with_installer_files(self):
        with tempfile.TemporaryDirectory() as td:
            root = self.make_target(td)
            (root / "usr/share/navi-installer").mkdir(parents=True)
            with mock.patch.object(ib, "run", return_value=types.SimpleNamespace(
                    returncode=0, stdout="", stderr="")), \
                 mock.patch.object(ib, "chroot_cmd"):
                with self.assertRaises(ib.InstallError):
                    ib.configure_target(str(root), {
                        "hostname": "navi", "timezone": "America/New_York",
                        "full_name": "",
                    }, "linux", "password")

    def test_main_validation_cli(self):
        for bad in (
            {"username": "root", "hostname": "navi", "timezone": "UTC", "password": "abcd"},
            {"username": "Bad Name", "hostname": "navi", "timezone": "UTC", "password": "abcd"},
            {"username": "bob", "hostname": "navi", "timezone": "UTC", "password": "a"},
            {"username": "bob", "hostname": "navi", "timezone": "UTC", "password": "abcd", "full_name": "a\nb"},
        ):
            cp = subprocess.run([sys.executable, str(BACKEND)],
                                input=json.dumps(bad), capture_output=True,
                                text=True, check=False)
            self.assertEqual(cp.returncode, 1, cp.stdout + cp.stderr)
            self.assertIn("ERROR", cp.stdout)


class MainFlowTests(unittest.TestCase):
    def test_main_runs_expected_sequence(self):
        with tempfile.TemporaryDirectory() as td:
            backup_dir = Path(td) / "backup"
            target_mount = Path(td) / "mnt"
            target_mount.mkdir()
            kpart = b"KP" * 32
            kpart_sha = hashlib.sha256(kpart).hexdigest()
            payload = {
                "TARGET_BYTES": "100",
                "TARGET_SHA256": "a" * 64,
                "TARGET_KPART_BYTES": str(len(kpart)),
                "TARGET_KPART_SHA256": kpart_sha,
                "TARGET_SOURCE": str(Path(td) / "rootfs.btrfs"),
            }
            Path(payload["TARGET_SOURCE"]).write_bytes(b"x" * 100)
            disk = dev("sda", "/dev/sda", "disk")
            state = dev("sda1", "/dev/sda1", "part")
            ka = dev("sda2", "/dev/sda2", "part")
            kb = dev("sda4", "/dev/sda4", "part")
            events = []

            def fake_run(cmd, **kw):
                events.append(cmd)
                return types.SimpleNamespace(returncode=0, stdout="", stderr="")

            def fake_backup(disk_path, slots, out):
                events.append(["backup", disk_path, tuple(slots)])
                Path(out).mkdir(parents=True, exist_ok=True)
                (Path(out) / "README.txt").write_text("backup\n")

            def fake_write_root(dev_path, src, nbytes, sha):
                events.append(["write_root", dev_path, src, nbytes, sha])

            def fake_configure(mountpoint, cfg, user, password):
                events.append(["configure", mountpoint, cfg, user, len(password)])

            def fake_kernels(kpart_bytes, sha, slots):
                events.append(["write_kernels", tuple(slots)])

            def fake_attrs(disk_path, nums):
                events.append(["attrs", disk_path, tuple(nums)])

            import builtins
            real_open = builtins.open
            def fake_open(file, mode="r", *args, **kwargs):
                if str(file) == ib.KPART_PATH:
                    return io.BytesIO(kpart)
                return real_open(file, mode, *args, **kwargs)

            stdout = io.StringIO()
            with mock.patch.object(ib, "read_env_file", return_value=payload), \
                 mock.patch.object(ib, "lsblk_devices", return_value=internal_devices()), \
                 mock.patch.object(ib, "find_internal_disk", return_value=(disk, state, ka, kb)), \
                 mock.patch.object(ib, "find_live_media", return_value=(payload["TARGET_SOURCE"], None)), \
                 mock.patch.object(ib, "backup_internal", side_effect=fake_backup), \
                 mock.patch.object(ib, "write_target_root", side_effect=fake_write_root), \
                 mock.patch.object(ib, "configure_target", side_effect=fake_configure), \
                 mock.patch.object(ib, "write_kernel_slots", side_effect=fake_kernels), \
                 mock.patch.object(ib, "set_kernel_attrs", side_effect=fake_attrs), \
                 mock.patch.object(ib, "run", side_effect=fake_run), \
                 mock.patch.object(ib, "TARGET_MOUNT", str(target_mount)), \
                 mock.patch.object(ib, "tempfile", wraps=tempfile) as tf, \
                 mock.patch.object(ib, "open", fake_open, create=True), \
                 mock.patch.object(ib.shutil, "copytree",
                                   side_effect=lambda src, dst: os.makedirs(dst, exist_ok=True)), \
                 mock.patch("sys.stdin", io.StringIO(json.dumps({
                     "username": "alice", "full_name": "", "hostname": "navi",
                     "timezone": "UTC", "password": "password123"}))), \
                 mock.patch("sys.stdout", stdout):
                tf.mkdtemp.return_value = str(backup_dir)
                ib.main()
            out = stdout.getvalue()
            self.assertIn("PROGRESS 100 Installation complete", out)
            self.assertIn("DONE internal UFS rootfs", out)
            self.assertEqual(events[0], ["backup", "/dev/sda", ("/dev/sda2", "/dev/sda4")])
            self.assertIn(["write_root", "/dev/sda1", payload["TARGET_SOURCE"], 100, "a" * 64], events)
            self.assertIn(["attrs", "/dev/sda", (2, 4)], events)


if __name__ == "__main__":
    unittest.main()
