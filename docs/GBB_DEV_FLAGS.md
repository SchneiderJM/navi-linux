# Navi GBB developer-mode flags and Ti50 CCD recovery prep

Status: **procedure documented; not applied yet.** Navi currently has GBB flags
`0x00000000` (normal developer-mode warning screen: 30 s delay, two loud beeps
at 20 s/20.5 s, and an active "Lock bootloader"/to-normal action that wipes
ChromeOS stateful data).

This is the one procedure for modifying AP firmware/GBB flags on Navi. It
always pre-enables the Ti50 CCD recovery capabilities before writing GBB, and
includes restore instructions for both bootable and unbootable (bricked)
outcomes. Do not modify SPI flash, GBB, VPD, Ti50 firmware, or other firmware
outside this procedure. Navi's internal UFS and ChromeOS recovery/miniOS
partitions are not touched here.

## Target state

Add these GBB flags while preserving any existing bits:

| Flag | Value | Effect |
|---|---|---|
| `VB2_GBB_FLAG_DEV_SCREEN_SHORT_DELAY` | `0x00000001` | Reduce the developer screen delay from 30 s to 2 s. The 20 s/20.5 s beeps are never reached. |
| `VB2_GBB_FLAG_FORCE_DEV_SWITCH_ON` | `0x00000008` | Force developer mode and make the lock/to-normal action fail (`VB2_ERROR_TO_NORM_NOT_ALLOWED` / `VB2_ERROR_API_DISABLE_DEV_NOT_ALLOWED`); hides the return-to-secure description, so the accidental "wipe everything" action is disabled. |
| `VB2_GBB_FLAG_FORCE_DEV_BOOT_USB` | `0x00000010` | Allow booting from external USB even if NVRAM `dev_boot_usb=0`. |

For Navi's current flags `0x0`, the target value is **`0x00000019`**.

Notes:

- Depthcharge still shows the developer screen for **2 seconds**; there is no
  GBB flag to reduce that to zero without replacing/changing the boot flow.
  `FORCE_DEV_SWITCH_ON` blocks the wipe action if that menu item is selected.
- External USB must still be the default boot target. `FORCE_DEV_BOOT_USB`
  only allows external boot; the automatic timeout target comes from NVRAM
  `dev_default_boot` (`usb`). Verify it with `crossystem` before changing flags.
- Changing GBB modifies a byte inside `WP_RO`, so Ti50 read-only verification
  must be disabled first (`AllowUnverifiedRo:always`) and kept disabled while
  the modified RO firmware is in place. Restore the original RO/GBB backup
  before restoring CCD/RO-verification defaults.

## Navi specifics

- Ti50 GSC (not Cr50): TPM/I2C probe reports `ti50 DT TPM 2.0 ... id 0x504a`;
  SuzyQ/CCD USB device is `18d1:504a`.
- AP SPI flash: 8 MiB `spi2.0` (`/dev/mtd0` on Linux); FMAP regions:
  - `WP_RO`: `0x00000000`-`0x003fffff`
  - `GBB`: `0x003f3000`-`0x003f5eff` (flags field at `0x003f300c`)
  - `RO_GSCVD`: `0x003f6000`-`0x003f7fff`
  - `RO_VPD`: `0x003f8000`-`0x003fffff`
  - `RW_NVRAM`: `0x00579000`-`0x0057afff`
- Backups contain device-unique VPD (`stable_device_secret_DO_NOT_SHARE`,
  serial numbers, calibration). Keep them private under `work/firmware-backup/`
  or an encrypted external disk; **never commit or share them**.
- `gsctool -a -o` (Open CCD) requires **real developer mode**, not forced-GBB
  developer mode. Complete CCD setup and capability configuration before
  setting `FORCE_DEV_SWITCH_ON`.
- CCD Open state is lost if GSC loses power/power is removed. CCD capabilities
  set to `Always` persist; `AllowUnverifiedRo:always` persists.
- SuzyQ cannot charge the device; charge Navi first. Only one USB-C port and one
  cable orientation exposes CCD on a given board (try the other port/flip the
  plug if `18d1:504a` does not enumerate).

### SuzyQ / CCD requirement

Ti50/CCD support on the device is necessary but **not sufficient** for external
host recovery. A normal USB-C cable only carries USB data/power; Ti50 CCD uses
the Type-C SBU pins in USB-C debug-accessory mode. Without a SuzyQable (or a
Servo v4 / equivalent debug accessory), the GSC USB interface (`18d1:504a`),
`raiden_debug_spi` flashing, and the GSC/AP/EC UART consoles do not enumerate.

This procedure **always** runs the CCD capability setup in Part B without
requiring a cable at that point, so the out-of-band recovery path is pre-enabled
before GBB is touched. A SuzyQ/Servo v4 is only needed when you actually use
that path: for an optional pre-write host rehearsal, or to recover if the AP
becomes unbootable. If you do not own one beforehand, buy or borrow one if you
brick; the persisted capabilities make that recovery possible.

**Warning:** if the AP becomes unbootable and no SuzyQ/Servo v4 is available,
the only remaining fallback is opening the device and using an external SPI
programmer. A debug accessory can be bought or built from a USB-C breakout per
the ChromiumOS CCD documentation.

## Prerequisites

- Navi charged (SuzyQ does not charge); only one USB-C port/orientation exposes
  CCD.
- ChromeOS developer shell with `futility`, `flashrom`, `crossystem`, `gsctool`
  (real developer mode, not GBB-forced).
- Linux host with `flashrom` built with `raiden_debug_spi` support
  (`flashrom -L | grep raiden_debug_spi`; ChromiumOS flashrom has it, current
  upstream flashrom also lists it) and root access, for the restore path.
- SuzyQ/Servo v4 for the out-of-band restore path when the AP cannot boot (not
  needed for Part B's ChromeOS CCD-capability setup).
- A private external USB/disk for backups (separate from Navi and the Arch USB
  stick); keep a second copy on the host.

## What is backed up (and what is not)

- Full 8 MiB AP SPI flash (includes `GBB`, `RO_GSCVD`, RO/RW firmware, VPD, and
  NVRAM), raw VPD copies, GBB/FMAP explicit state, `crossystem`/`gsctool`/WP
  metadata.
- Optional read-only internal partition table record, e.g.
  `sudo cgpt show /dev/sda > "$BACKUP_DIR/internal-sda-cgpt.txt" 2>&1` (do not
  write `/dev/sda*`).
- Ti50 firmware itself is **not** modified or backed up here; only its
  settings/capabilities are recorded. EC firmware and internal UFS contents are
  not touched by this procedure. Keep the validated Arch USB image and ChromeOS
  recovery USB available as separate recovery media.

## Safety rules

1. Keep the validated Arch USB image (`424c0400...` or newer known-good) and a
   ChromeOS recovery USB untouched as recovery media.
2. Complete and verify all backups and Ti50 CCD recovery capabilities (all
   persistent `Always` capabilities in Part B) before modifying GBB.
3. Never run `ccd reset factory` (the GSC documentation notes it can
   permanently disable write protection). Do not enable CCD testlab mode or
   change GSC firmware as part of this procedure.
4. Stop immediately if hashes/readback differ or a write protection step does
   not verify.
5. Run the ChromeOS steps in a ChromeOS developer shell (VT2) as root, e.g.
   `Ctrl+Alt+Right-arrow` (F2) → login `chronos` → `sudo -i`. If `sudo -i` is
   not available, prefix each command with `sudo`.

## Part A — Backups in ChromeOS

First check the tools are available in the ChromeOS shell:

```bash
for c in futility flashrom crossystem gsctool; do command -v "$c"; done
```

Save to a separate external USB stick mounted by ChromeOS (not internal UFS) so
a broken ChromeOS or wiped stateful partition cannot lose the backups. Set
`BACKUP_DIR` to that location. Copy the result to the host and keep a second
copy.

```bash
BACKUP_DIR=/media/removable/BACKUP/navi-firmware-$(date +%Y%m%d-%H%M%S)
sudo mkdir -p "$BACKUP_DIR"
sudo chmod 700 "$BACKUP_DIR"
```

Read the complete 8 MiB AP SPI flash twice and verify they are identical:

```bash
sudo futility read "$BACKUP_DIR/navi-spi-full-1.bin"
sudo futility read "$BACKUP_DIR/navi-spi-full-2.bin"
ls -l "$BACKUP_DIR"/navi-spi-full-*.bin
sha256sum "$BACKUP_DIR"/navi-spi-full-*.bin | tee "$BACKUP_DIR/spi-sha256.txt"
cmp "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-full-2.bin"
```

The size must be `8388608` bytes (`0x800000`). `futility read` defaults to the `internal` programmer; do not pass `-p host`
(libflashrom does not have a programmer named `host`). If it still fails, try
`futility read -p internal ...`, or read `/dev/mtd0` from the Arch USB
(`sudo cat /dev/mtd0 > ...`); do not continue until two reads match.

Save the current GBB state, FMAP, VPD, and metadata:

```bash
sudo futility gbb --flags "$BACKUP_DIR/navi-spi-full-1.bin" | tee "$BACKUP_DIR/gbb-flags-before.txt"
sudo futility gbb --flags --explicit "$BACKUP_DIR/navi-spi-full-1.bin" > "$BACKUP_DIR/gbb-flags-explicit-before.txt"
sudo futility dump_fmap -h "$BACKUP_DIR/navi-spi-full-1.bin" > "$BACKUP_DIR/fmap.txt"
sudo cp /sys/firmware/vpd/ro_raw "$BACKUP_DIR/vpd-ro.bin"
sudo cp /sys/firmware/vpd/rw_raw "$BACKUP_DIR/vpd-rw.bin"
sudo sha256sum "$BACKUP_DIR"/vpd-*.bin > "$BACKUP_DIR/vpd-sha256.txt"
{
  echo "date: $(date -u)"
  echo '--- crossystem ---'
  crossystem
  echo '--- gsctool -a -f ---'
  gsctool -a -f
  echo '--- gsctool -a -I ---'
  gsctool -a -I
  echo '--- gsctool -a -w ---'
  gsctool -a -w
  echo '--- futility flash --wp-status ---'
  futility flash --wp-status
} > "$BACKUP_DIR/pre-change-state.txt" 2>&1
```

Expected: `flags: 0x00000000`; `GBB` region at `0x003f3000` size `0x2f00`;
full file size `8388608` bytes. `futility gbb --flags` should print only the
`flags:` line.

Do not proceed until `navi-spi-full-1.bin` has been copied to the host and the
SHA-256 matches.

## Part B — Open Ti50 CCD and enable persistent recovery (always)

Do this **before** setting GBB flags, while real developer mode is active
(`crossystem mainfw_type` should report `developer`/dev mode, not forced-GBB
mode). No SuzyQ is required for this part; it uses the AP's TPM/flashrom path.

`gsctool -a -o` starts the Ti50 CCD open sequence. It prompts for multiple
power-button presses over several minutes; follow the prompts exactly ("Another
press will be required!" means wait for the next prompt before pressing).
Opening CCD makes GSC forget developer mode, so the next boot may report an
invalid OS or bootloop. Re-enter real developer mode using the ChromeOS
recovery key sequence (Esc + Refresh/F2 + Power, then Ctrl+D, then Enter) and
get back to a ChromeOS VT2 root shell.

```bash
gsctool -a -I
```

Confirm the CCD state is `Opened`/`Open` (output formatting varies by gsctool).
If it is not open because power was lost, re-run `gsctool -a -o` in real
developer mode.

Set the persistent capabilities. `AllowUnverifiedRo:always` is **mandatory**
before any write to `WP_RO`/GBB; the others enable AP/EC flashing and reopening
CCD after the AP becomes unbootable:

```bash
gsctool -a -I AllowUnverifiedRo:always
gsctool -a -I OverrideWP:always
gsctool -a -I FlashAP:always
gsctool -a -I FlashEC:always
gsctool -a -I OpenNoDevMode:always
gsctool -a -I OpenFromUSB:always
gsctool -a -I
```

Each capability change may prompt for a power-button press; complete the
prompts. Verify in `gsctool -a -I` that `AllowUnverifiedRo`, `OverrideWP`,
`FlashAP`, `FlashEC`, `OpenNoDevMode`, and `OpenFromUSB` show `Always`.

There is no separate "SuzyQ mode" switch. The capabilities that actually enable
SuzyQ/CCD flashing are `FlashAP:always` (allows AP SPI programming over CCD
regardless of CCD privilege state) plus `OverrideWP:always` (allows GSC to
override hardware write protect). `OpenNoDevMode:always` +
`OpenFromUSB:always` make it possible to run `ccd open` from the GSC console
without developer mode if the AP is unbootable, after the transient CCD Open
state is lost. `AllowUnverifiedRo:always` lets the modified RO/GBB boot and is
required before disabling WP. `FlashEC:always` optionally does the same for EC
flashing. All persist across power cycles; the SuzyQ cable is still required to
attach a host to Ti50's CCD USB interface when using the recovery path.

Complete a cold power-off/power-on now, boot ChromeOS, and verify with
`gsctool -a -I` that all six capabilities still show `Always`. This confirms the
recovery path is pre-enabled before GBB is touched.

Security tradeoff: these capabilities let someone with physical access to the
SuzyQ/CCD port flash AP/EC firmware and override WP even while CCD is locked.
That is intentional for brick recovery. Keep the device physically secure; to
revert later, restore the original RO firmware first and set the capabilities
back to `default` (keep `AllowUnverifiedRo:always` while modified RO remains).

## Part C — Prepare and verify the offline GBB candidate

In ChromeOS, make a candidate copy and change only the flags:

```bash
cp "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-candidate.bin"
futility gbb --set --flags=0x19 "$BACKUP_DIR/navi-spi-candidate.bin"
futility gbb --flags "$BACKUP_DIR/navi-spi-candidate.bin"
futility gbb --flags --explicit "$BACKUP_DIR/navi-spi-candidate.bin"
cmp -l "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-candidate.bin"
```

Expected explicit flags:

```
VB2_GBB_FLAG_DEV_SCREEN_SHORT_DELAY
VB2_GBB_FLAG_FORCE_DEV_SWITCH_ON
VB2_GBB_FLAG_FORCE_DEV_BOOT_USB
```

If the original flags are `0x0`, `cmp -l` must show exactly one changed byte,
at zero-based offset `0x003f300c` (`0x00` → `0x19`). `cmp -l` reports 1-based
byte position `4141069` with values `0` and `31` (octal). If original flags are
nonzero, compute `current | 0x19`, review it, and use that value instead of
overwriting unrelated bits. If any other byte differs, stop.

## Part D — Disable write protection and rehearse the internal write

Confirm these preconditions first:

```bash
crossystem mainfw_type
crossystem dev_default_boot
crossystem dev_boot_usb
```

`mainfw_type` should be `developer`; `dev_default_boot` should be `usb` and
`dev_boot_usb` should be `1` so the 2 s timeout boots the Arch USB by default.
If they are not set, set them while in ordinary developer mode:

```bash
crossystem dev_default_boot=usb
crossystem dev_boot_usb=1
```

Now disable both layers of AP flash write protection. `gsctool -a -w disable`
requires `AllowUnverifiedRo:always` and `OverrideWP`; it may prompt for a power
button press. Disabling hardware WP via `gsctool` lasts until GSC loses
power/reboots (not merely an AP reboot).

```bash
gsctool -a -w
futility flash --wp-status
gsctool -a -w disable
gsctool -a -w
futility flash --wp-disable
futility flash --wp-status
```

`gsctool -a -w` should report hardware WP disabled/forced off; `futility flash
--wp-status` should report WP disabled.

Do an internal write rehearsal by writing the original (unchanged) flags through
ChromeOS and verifying readback:

```bash
ORIG_FLAGS=$(futility gbb --flags "$BACKUP_DIR/navi-spi-full-1.bin" | awk '{print $2}')
echo "original flags: $ORIG_FLAGS"
futility gbb --flash --flags="$ORIG_FLAGS"
sudo futility read "$BACKUP_DIR/navi-spi-rehearsal.bin"
cmp -l "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-rehearsal.bin"
```

Expect zero differences, or only `RW_NVRAM` differences (`0x00579000`-
`0x0057afff`) if state changed while ChromeOS was running. If anything else
differs, stop and restore the original backup before continuing. If you already
have a SuzyQ, you can additionally verify the host read/write path via Part F's
SuzyQ commands before the real write; this is optional and not required for the
procedure.

## Part E — Write the flags, restore protection, and validate

With WP still disabled and back in ChromeOS:

```bash
futility gbb --flash --flags=0x19
```

This is **not a full firmware reflash**: `futility gbb --flash` reads the FMAP
+ GBB, rewrites only the 12 KiB `GBB` region (`0x003f3000`-`0x003f5eff`), and
refuses if write protection is still enabled. Full-image flashrom writes are
only for rollback/recovery. Then read back and verify:

```bash
sudo futility read "$BACKUP_DIR/navi-spi-after.bin"
futility gbb --flags --explicit "$BACKUP_DIR/navi-spi-after.bin"
cmp -l "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-after.bin"
```

Expected: `flags: 0x00000019` with the three named flags above. `cmp -l` should
show the single flags byte at `0x003f300c`; if `RW_NVRAM` changed during ChromeOS
runtime, differences confined to `0x00579000`-`0x0057afff` are expected
state/NVRAM updates — verify nothing outside `GBB` and `RW_NVRAM` changed.
If `cmp` shows unexpected changes, restore the original backup before
rebooting.

Re-enable software write protection, then restore hardware WP to the default
battery-presence policy:

```bash
futility flash --wp-enable
futility flash --wp-status
gsctool -a -w follow
gsctool -a -w
gsctool -a -I
```

`futility flash --wp-status` should show `WP status: enabled`; `gsctool -a -w`
should show WP enabled/following battery presence (with battery connected);
`gsctool -a -I` should still show the persistent recovery capabilities as
`Always` and `AllowUnverifiedRo` as `Always`.

Do a full cold power-off/power-on and verify:

- developer screen appears for about 2 s, with no 20 s double beep;
- selecting the lock/to-normal action does not wipe (it should be rejected;
  the return-to-secure description is hidden) — if testing this, do not expect
  data wipe and do not proceed if it wipes;
- default timeout boots the Arch USB;
- after another ChromeOS boot, `crossystem wpsw_cur` is `1`;
- `gsctool -a -I` still shows the recovery capabilities as `Always`.

## Part F — Restore / brick recovery

Keep the original `navi-spi-full-1.bin` (and its SHA-256) until the change has
been validated and you no longer need the modified flags.

### AP still boots (ChromeOS/Linux or recovery shell)

Disable WP as in Part D, then restore either the original GBB flags or the
complete backup:

```bash
# Restore original flags only (use the exact value from gbb-flags-before.txt;
# for this device it is 0x0):
sudo futility gbb --flash --flags=0x0

# Or restore the complete original flash image:
sudo flashrom -p host -w "$BACKUP_DIR/navi-spi-full-1.bin"
```

For the full restore use the programmer matching the booted environment
(ChromeOS `flashrom -p host`/`-p internal` as supported; `-p linux_mtd` in
Linux with `/dev/mtd0`). Then
re-enable SW WP with `futility flash --wp-enable` and restore HW WP with
`gsctool -a -w follow`.

### AP does not boot (SuzyQ/CCD out-of-band recovery)

1. **Temporary Ti50 RO-verification bypass (15 minutes):** hold Power, press
   Refresh/F2 twice, release Power; repeat the whole sequence a second time
   (the Chromebook clamshell sequence from the ChromiumOS 2023+ firmware-unlock
   guide). This temporarily disables RO firmware verification; it does not
   repair a corrupted RO image.
2. **Connect SuzyQ/Servo v4 to the host and Navi.** Navi must have charge
   (SuzyQ cannot charge). Try the other USB-C port or flip the cable if
   `18d1:504a` does not enumerate.
3. **Open the GSC console if CCD is locked:** use the lowest `/dev/ttyUSB*`
   device at 115200 baud, check `ccd`, and if locked run `ccd open` (allowed
   because `OpenNoDevMode`/`OpenFromUSB` are `Always`; press the power button
   when prompted) and `wp disable`. If cable detection is flaky, run
   `rddkeepalive enable` on the GSC console.
4. **Disable software write protection if still enabled:** from a host with
   ChromiumOS futility, run `futility flash --ccd_without_servod --wp-disable`
   (or `futility flash --programmer='raiden_debug_spi:target=AP' --wp-disable`).
5. **Verify host read access**, then restore the original image:

   ```bash
   lsusb | grep -i 18d1:504a
   sudo flashrom -p raiden_debug_spi:target=AP -r /tmp/navi-rescue-current.bin
   sudo flashrom -p raiden_debug_spi:target=AP -w "$BACKUP_DIR/navi-spi-full-1.bin"
   sudo flashrom -p raiden_debug_spi:target=AP -r /tmp/navi-restored.bin
   cmp -n 4194304 "$BACKUP_DIR/navi-spi-full-1.bin" /tmp/navi-restored.bin
   ```

   Or restore only the original GBB region:

   ```bash
   sudo flashrom -p raiden_debug_spi:target=AP \
     --fmap-file "$BACKUP_DIR/navi-spi-full-1.bin" -i GBB \
     -w "$BACKUP_DIR/navi-spi-full-1.bin"
   ```

6. **Reboot.** If the device still does not boot after restoring original GBB,
   restore the full original image and check the Ti50 recovery/RO-verification
   state; a full original RO restore is the recovery target.

**Optional SuzyQ pre-write check:** if you already own a SuzyQ before doing
Part E, after Part D disables WP you can run the host read above and rewrite the
original GBB region with identical bytes before the real flag write:

```bash
sudo flashrom -p raiden_debug_spi:target=AP \
  --fmap-file "$BACKUP_DIR/navi-spi-full-1.bin" -i GBB \
  -w "$BACKUP_DIR/navi-spi-full-1.bin"
```

Then read back and compare `WP_RO`; if it fails, stop and fix CCD/WP before
writing `0x19`. After the AP reset, boot back into ChromeOS and re-disable WP if
the reset re-enabled either layer. This is an optional extra check; Part B's
pre-enabled capabilities plus Part F's commands are the recovery path.

### Restoring Ti50 CCD defaults (optional, only after original RO restored)

After restoring the original RO/GBB image, capabilities can be returned to
defaults (this also removes persistent SuzyQ flashing access, so do it only
after you are satisfied with recovery readiness):

```bash
gsctool -a -I AllowUnverifiedRo:default
gsctool -a -I OverrideWP:default
gsctool -a -I FlashAP:default
gsctool -a -I FlashEC:default
gsctool -a -I OpenNoDevMode:default
gsctool -a -I OpenFromUSB:default
gsctool -a -I
```

Do not set `AllowUnverifiedRo` back to `default` while modified RO firmware
(flags `0x19`) is still installed.
