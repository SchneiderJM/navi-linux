# Navi live installer

Scope: source for the live USB installer GUI/backend and their tests.

- `navi-installer.cpp` — Qt6 Widgets GUI (username, optional full name,
  hostname, timezone, password + confirm, confirmation checkbox, progress/log,
  reboot button). It detects stock ChromeOS (`STATE` ext4 + `ROOT-A/B`) vs an
  existing Navi Linux rootfs (`btrfs` label `navi-root`) via
  `install-backend.py --detect`, adjusts wording/confirmation accordingly, and
  passes settings as JSON on stdin to the backend through live-only
  passwordless sudo so passwords never appear in argv/logs.
- `install-backend.py` — root backend. Writes the embedded generic target
  `rootfs.btrfs` to internal UFS `STATE` (`sda1`), grows btrfs to the partition,
  saves pre-install GPT metadata + original `KERN-A/B` payloads under
  `/var/backups/navi-installer-<stamp>/`, configures hostname/timezone/account
  (rename `linux`, move home, update subuid/subgid, chpasswd, root locked,
  `%wheel` normal password sudo, copy live NetworkManager profiles with
  permissions adjusted), installs the signed UFS kpart into internal
  `KERN-A`/`KERN-B`, and sets kernel GPT attrs priority 15 / tries 0 /
  successful (`GUID:48,49,50,51,56`). It leaves ChromeOS recovery/root/OEM/EFI
  partitions untouched.
- Target invariant: no `/usr/share/navi-installer`, no live overlay, no
  squashfs (installed rootfs is real btrfs); the live rootfs uses squashfs only
  on the USB. Stock ChromeOS install requires developer mode; keep a ChromeOS
  recovery USB.
- Build: `arch-navi/tools/build-navi-installer.sh [ROOTFS_DIR [OUTPUT]]`.
- Unit tests (no root/hardware):
  `arch-navi/userspace/tests/test_install_backend.py` (run by
  `check-public-repo.sh`).
