# Navi fingerprint stack (ELAN sensor / Nuvoton fingerprint MCU)

Status: **working and live-validated end-to-end on Arch image
`424c0400...` (built 2026-12-31 21:09 UTC; live-validated on device
2026-12-31 with the PAM fix baked in; same stack is baked into the current
internal-UFS install from live image `49ab77b7...`, but fresh-install
fingerprint enrollment/SDDM/KScreenLocker re-validation is still pending)**: KDE System Settings enrollment,
fprintd `verify-match`, KScreenLocker Meta+L fingerprint unlock, SDDM password
login, and SDDM fingerprint login all succeeded. The initial realization
happened on `0d9f019d...` with temporary `/tmp/fp-test` libfprint examples
(enroll succeeded, same-finger verify returned `MATCH`, a partial touch
returned `LOW COVERAGE`/no-match); previous `e480f9e3...` was live-validated
for KDE enrollment/KScreenLocker and is archived under
`work/archive/navi-arch-e480f9e3/`.

## Hardware / kernel interface

- Fingerprint MCU on `spi5` (`google,cros-ec-fp`), DT enabled by kernel commit
  #27; mainline `cros-ec-chardev` creates `/dev/cros_fp`.
- Sensor reports `FP_INFO` v3: **ELAN** vendor `ELAN`, product `0x903`, model
  `0x4f4f`, version `0x100b`; image 80x80 @ 14 bpp GREY; 6 capture formats;
  template format v4; max 3 templates; template size 19384 bytes.
- Firmware: `buccaneer_v2.0.26328-821504380b` (RO) /
  `buccaneer_v2.0.30480-e5a8f3e0c7` (RW), active RW.
- No kernel source patch is needed beyond existing DT enablement; no FPMCU
  firmware flashing is performed.

## Userspace stack

- `libfprint-crfpmoc` local package (see
  `arch-navi/packages/libfprint-crfpmoc/`): `crfpmoc` match-on-chip driver
  from `lugnut42/libfprint` commit `e0cebe40` (downstream of libfprint MR
  !512). This is installed into the rootfs; stock Arch `libfprint` lacks the
  driver.
- Stock `fprintd` 1.94.5 provides `net.reactivated.Fprint` D-Bus,
  `/usr/lib/security/pam_fprintd.so`, and CLI tools (`fprintd-enroll`,
  `fprintd-verify`, `fprintd-list`, `fprintd-delete`).
- KDE Plasma 6.8.4 already ships:
  - `kcm_users` fingerprint enrollment UI (calls `net.reactivated.Fprint`)
  - `kscreenlocker` fingerprint UI and `/usr/lib/pam.d/kde-fingerprint` using
    `pam_fprintd.so`
  - `fprintd.service` has `StateDirectory=fprint` (root 0700) and
    `DeviceAllow=/dev/cros_fp rw`; D-Bus activates it on demand.
- Login manager: **SDDM 0.21** with Breeze theme. Tracked
  `/etc/pam.d/sddm` tries typed-password (`pam_unix`) first so KWallet can
  auto-unlock, then `pam_fprintd.so` as a sufficient fallback; submitting the
  empty password field starts fingerprint verification (password fallback is
  preserved). Plasma Login Manager (`plasmalogin`) remains installed but is
  disabled. See "SDDM login" below for testing status.
- Machine key/template encryption: `/var/lib/fprint/.crfpmoc/key` (root-only
  0600, generated once) and encrypted print metadata under `/var/lib/fprint`.
  The key is not TPM-sealed (driver limitation); losing it only requires
  re-enrollment. Keep password fallback everywhere.

## Live prototype validation (2026-12-31, before image rebuild)

Temporary examples + libraries in `/tmp/fp-test` (not installed in that image)
on `0d9f019d...`:
- `enroll` selected left index; after initial relocation/coverage retries,
  firmware reached 100%, template downloaded (19384 bytes, `FP3`) and saved to
  `test-storage.variant`.
- `verify` loaded/uploaded template and returned `MATCH!` on the same finger
  (event `0x10000001`, match index 0).
- A light/partial touch returned `LOW COVERAGE` status 4 and `NO MATCH!`
  (driver reports no-match rather than retry; press firmly/centered).
- Enrollment progress values (e.g. 61%) are firmware coverage percentage;
  several captures plus slightly varied finger positions are normal. Error 2
  (`IMMOBILE`, same/too-similar placement) asks to lift and try again.

## Live KDE/fprintd validation on `e480f9e3...` (2026-12-31)

- **Enrollment via KDE:** System Settings → Users → current user → Fingerprint
  enrolled `right-middle-finger` (progress stages logged through
  `fingerprint enroll stage pass`); stored encrypted template at
  `/var/lib/fprint/linux/crfpmoc/0/8` (root-only; 19466 bytes), machine key
  `/var/lib/fprint/.crfpmoc/key` (root 0600, 76 bytes). `fprintd-list` reports
  one enrolled finger.
- **Daemon verify:** `fprintd-verify linux` returned
  `Verify result: verify-match (done)`.
- **Lock-screen unlock:** KScreenLocker (`kde-fingerprint` PAM service)
  unlocked the plasma session with the enrolled finger. Logs also show
  normal `fprintd.service` D-Bus activation/deactivation after use.
- **KCM notice:** the Users dialog says “Logging into the system with your
  fingerprint is not yet supported” — this is generic KDE text from the
  `plasmalogin` era; it does not reflect the SDDM PAM configuration added
  after the initial validation. Screen unlock is supported by KScreenLocker;
  SDDM login via `pam_fprintd` is configured (see below).
- **Known quirks:**
  - Enrollment is finicky: only good captures advance the KCM progress
    (stages logged at 1/6 increments); low-coverage or `IMMOBILE` retries are
    silent in the dialog, so it can look unresponsive for a few attempts. Press
    flat and firm, lift fully, pause between touches, and retry (varying
    placement slightly); several good captures are needed.
  - If the sensor is tapped immediately after locking, `kscreenlocker_greet`
    can log `Worker not ready yet, cannot authenticate.` while the
    `kscreenlocker_worker kde-fingerprint` process starts; wait a moment or
    tap again and it unlocks. Logs later show
    `Worker did not terminate in time, killing it.` after successful unlock
    (cosmetic cleanup).
  - Enrollment dialog emits `FingerprintDialog.qml:72: Unable to assign
    [undefined] to bool` (cosmetic QML warning); a tap right after enrollment
    completion can appear to do nothing because the dialog/state has already
    moved on.
  - A partial/low-coverage touch returns no-match; press firmly and centered.
  - SDDM fingerprint login looks like a hang while `pam_fprintd` waits; the
    greeter info message prompts for the finger. Fingerprint-only login leaves
    KWallet locked.
- **Not enabled by default:** fingerprint for `sudo`/polkit/admin prompts is
  not wired into `system-auth`; screen unlock (`kde-fingerprint`) and SDDM
  login (`/etc/pam.d/sddm`) are enabled (password fallback remains). A
  wrong-finger rejection has only been checked as low-coverage/no-match in
  the prototype; add an explicit wrong-finger UI test if desired.

## SDDM login

The image uses **SDDM 0.21** instead of `plasmalogin`:

- `/etc/sddm.conf.d/10-navi.conf`: X11 greeter, Breeze theme; Plasma desktop
  sessions still run Wayland (`/usr/share/wayland-sessions/plasma.desktop`).
- `/etc/pam.d/sddm`:
  ```
  auth [success=1 new_authtok_reqd=1 default=ignore] pam_unix.so try_first_pass likeauth nullok
  auth sufficient pam_fprintd.so
  -auth optional pam_gnome_keyring.so
  -auth optional pam_kwallet5.so
  auth required pam_permit.so
  ```
  followed by standard account/password/session stacks. The trailing
  `pam_permit.so` is required: without it, when `pam_unix` succeeds and jumps
  over `pam_fprintd` to the end of the auth stack, PAM returns Permission
  denied. (`pam_env.so` as the trailing required auth module also failed in
  this setup; keep it in the session stack only.)
- At the SDDM login prompt: type your password and press Enter (normal login +
  KWallet unlock), or leave the password field empty and press Enter/click the
  arrow. PAM starts `pam_fprintd`; SDDM/Greeter appears busy while waiting and
  logs/displays “Place your right middle finger on the fingerprint reader”;
  scan the finger to log in. You can retry with a password afterward. SDDM has
  no dedicated fingerprint button; this is the normal PAM flow on Breeze.
- **Live-validated 2026-12-31 on device; clean flash validated 2027-01-01:**
  password login, fingerprint login (empty password + Enter then scan), KDE
  enrollment, and KScreenLocker unlock. Fingerprint-only login leaves KWallet
  locked (no password token). The FPMCU reports coverage progress 0-100% and
  needs roughly 13-14 good captures (each good capture adds ~7-8% coverage),
  while `crfpmoc` advertises only 5 stages — the KCM progress stops updating
  around 5/6 (`.833`) even though enrollment is still accumulating coverage;
  keep scanning until firmware reaches 100% and commits/downloads.
- `sddm.service` is enabled and `/etc/systemd/system/display-manager.service`
  points to it; `plasmalogin.service` is disabled.
- This SDDM configuration is built into the image; live validation status is
  recorded in `ARCH_KDE.md` / `CHECKPOINT.md` and the daily readiness matrix.

## How to use

- Enroll: **System Settings → Users → current user → Fingerprint** (or CLI
  `fprintd-enroll`).
- Verify: `fprintd-verify` or lock the screen and use the fingerprint icon;
  KScreenLocker uses `kde-fingerprint` PAM with password fallback.
- Delete/list: System Settings UI or `fprintd-delete`, `fprintd-list`.
- Sudo/polkit fingerprint auth is optional and **not enabled by default**;
  enable deliberately via PAM (`pam_fprintd`) if wanted. Do not make
  fingerprint the sole authentication path.
- Max 3 templates on this FPMCU; identify fails if more than the device slot
  count are loaded.
- Do not flash/update FPMCU firmware from Linux. `/dev/cros_fp` is root-only;
  fprintd runs as root via systemd and gets `/dev/cros_fp` access through
  `DeviceAllow`.

## Rebuilding the local libfprint package

See `arch-navi/packages/libfprint-crfpmoc/PKGBUILD` (source pinned commit
`e0cebe40`; build on aarch64/Arch with `meson`, `ninja`, `glib2-devel`,
`pkgconf`). The current rootfs contains the installed `libfprint-crfpmoc`
1.94.100-1 and `fprintd` 1.94.5-2 packages; build dependencies (`meson`,
`ninja`, `pkgconf`, `glib2-devel`, `python-tqdm`) were removed after building.
