# Navi GBB developer-mode flags and Ti50 CCD recovery prep

Status: **procedure documented; not applied yet.** Navi currently has GBB flags
`0x00000000` (normal developer-mode warning screen: 30 s delay, two loud beeps
at 20 s/20.5 s, and an active "Lock bootloader"/to-normal action that wipes
ChromeOS stateful data).

This is the only approved procedure for modifying AP firmware/GBB flags on
Navi. Do not modify SPI flash, GBB, VPD, Ti50 firmware, or other firmware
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

### Do I need a SuzyQ cable?

Ti50/CCD support on the device is necessary but **not sufficient** for external
host recovery. A normal USB-C cable only carries USB data/power; Ti50 CCD uses
the Type-C SBU pins in USB-C debug-accessory mode. Without a SuzyQable (or a
Servo v4 / equivalent CCD debug accessory) on the host, the GSC USB interface
(`18d1:504a`), `raiden_debug_spi` flashing, and the GSC/AP/EC UART consoles do
not enumerate. A debug accessory can be bought or built from a USB-C breakout
per the ChromiumOS CCD documentation.

You can still do the ChromeOS-side steps (full SPI backup, `gsctool -a -o`,
setting persistent CCD capabilities, disabling WP, `futility gbb --flash`) with
no SuzyQ because those use the AP's TPM/flashrom path. While the AP still boots
ChromeOS/Linux/recovery, that same path can restore the original GBB/SPI image.
What a SuzyQ adds is the out-of-band recovery path when the AP is unbootable,
plus the host read/write rehearsal that proves `FlashAP`/`OverrideWP` recovery
actually works. Treat the SuzyQ rehearsal as required before writing GBB for
the safest procedure; without one, the only hardware fallback for a dead AP is
opening the device and using an external SPI programmer.

## Prerequisites

- Navi charged (SuzyQ does not charge) and a SuzyQ or Servo v4 Type-C debug
  cable; only one USB-C port/orientation exposes CCD.
- ChromeOS developer shell with `futility`, `flashrom`, `crossystem`, `gsctool`
  (real developer mode, not GBB-forced).
- Linux host with `flashrom` built with `raiden_debug_spi` support
  (`flashrom -L | grep raiden_debug_spi`; ChromiumOS flashrom has it, current
  upstream flashrom also lists it) and root access.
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
2. Complete and verify all backups and Ti50 CCD recovery capabilities before
   modifying GBB. If you have a SuzyQ/Servo cable, also complete the host
   read/write rehearsal in Part C. If you do not, follow the no-SuzyQ variant in
   Part C and understand that the external host recovery path is only exercised
   if/when a cable is needed.
3. Never run `ccd reset factory` (the GSC documentation notes it can
   permanently disable write protection). Do not enable CCD testlab mode or
   change GSC firmware as part of this procedure.
4. Stop immediately if hashes/readback differ, a write protection step does not
   verify, or SuzyQ recovery does not work.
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
sudo futility read -p host "$BACKUP_DIR/navi-spi-full-1.bin"
sudo futility read -p host "$BACKUP_DIR/navi-spi-full-2.bin"
ls -l "$BACKUP_DIR"/navi-spi-full-*.bin
sha256sum "$BACKUP_DIR"/navi-spi-full-*.bin | tee "$BACKUP_DIR/spi-sha256.txt"
cmp "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-full-2.bin"
```

The size must be `8388608` bytes (`0x800000`). If `futility read -p host` fails,
check `flashrom -p host -r ...` or `flashrom -p linux_mtd -r ...`; do not
continue until two reads match.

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

## Part B — Open Ti50 CCD and enable persistent recovery

Do this **before** setting GBB flags, while real developer mode is active
(`crossystem mainfw_type` should report `developer`/dev mode, not forced-GBB
mode).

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
before any write to `WP_RO`/GBB; the others make AP/EC flashing and reopening
CCD possible even if the AP cannot boot:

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
flashing. All are set in the Part B commands above and persist across power
cycles; the SuzyQ cable is still required to attach the host to Ti50's CCD USB
interface.

Security tradeoff: these capabilities let someone with physical access to the
SuzyQ/CCD port flash AP/EC firmware and override WP even while CCD is locked.
That is intentional for brick recovery. Keep the device physically secure; to
revert later, restore the original RO firmware first and set the capabilities
back to `default` (keep `AllowUnverifiedRo:always` while modified RO remains).

## Part C — Verify SuzyQ/CCD recovery before writing (if you have a cable)

Connect the SuzyQ cable to the host and Navi (SuzyQ cannot charge; ensure Navi
is charged). On the host:

```bash
lsusb | grep -i 18d1:504a
sudo flashrom -p raiden_debug_spi:target=AP -r /tmp/navi-ccd-check.bin
ls -l /tmp/navi-ccd-check.bin
cmp -n 4194304 /path/to/navi-firmware-.../navi-spi-full-1.bin /tmp/navi-ccd-check.bin
```

- `18d1:504a` is Ti50 CCD. If it does not enumerate, try the other USB-C port
  and flip the cable; check `dmesg`/udev and run `flashrom` as root.
- The first 4 MiB is read-only `WP_RO` and must match the ChromeOS backup
  byte-for-byte. (Bytes above that, e.g. `RW_NVRAM`, can legitimately change
  between boots; compare full flash only for a same-boot backup.)
- `flashrom` puts the AP into reset while reading; Navi will reboot/halt after
  the command. Reboot back into ChromeOS if needed.
- Optional if CCD consoles are flaky: open the GSC console via the lowest
  `/dev/ttyUSB*` device (115200 baud) and run `rddkeepalive enable`, or check
  `ccd`/`wp` state from the GSC console. Prefer a normal SuzyQ connection when
  possible.

Do **not** proceed if SuzyQ read fails or the read-only region mismatch occurs.

### No-SuzyQ variant: prepare now, buy a cable only if needed

You can open CCD and enable the persistent recovery capabilities in Part B
without owning a SuzyQ: `gsctool -a -o` and `gsctool -a -I ...` use the AP's
TPM vendor interface, not the external CCD USB interface. The capabilities
(`AllowUnverifiedRo`, `OverrideWP`, `FlashAP`, `FlashEC`, `OpenNoDevMode`,
`OpenFromUSB` all `always`) are stored in Ti50 and persist across power cycles;
CCD Open state itself does not, but `OpenNoDevMode` + `OpenFromUSB` are
specifically what let you reopen CCD from the GSC console later if the AP cannot
boot.

If no cable is available before the change:

1. Complete Part A backups and Part B CCD open + persistent capabilities.
2. Cold power-off/power-on and verify with `gsctool -a -I` that all six
   capabilities still show `Always` (and `AllowUnverifiedRo` is not `default`).
   Keep the backup file and its SHA-256 stored off Navi.
3. Before the final flag write, do an **internal write rehearsal** in ChromeOS
   after Part E disables WP: write the original GBB flags back with the same
   `futility gbb --flash` mechanism, read back full SPI, verify it matches
   (allowing only expected `RW_NVRAM` drift), and cold-boot once. Re-check WP and
   re-disable it before the real write. This proves the internal write/readback
   path, though not the external CCD host path.
4. If the final write leaves the AP unbootable, first try booting a ChromeOS
   recovery USB; if an OS cannot boot, buy/borrow a SuzyQ or Servo v4 and use
   the rollback section below. The capabilities were already enabled, so from
   the GSC console `ccd open` (press power button when prompted) and `wp disable`
   are available without developer mode. You may need ChromiumOS `futility`
   (`futility flash --ccd_without_servod --wp-disable`) on the host to clear
   software WP before restoring the full backup.
5. Residual risk: without a cable you cannot pre-test the external host flash
   path or the Ti50 CCD console before relying on them. The internal rehearsal
   and persistent `Always` capabilities substantially reduce that risk, but if
   the AP is bricked and no SuzyQ is available, the fallback is opening the
   device and using an external SPI programmer.

## Part D — Prepare and verify the offline GBB candidate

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

## Part E — Disable write protection and rehearse host write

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

**Optional SuzyQ recovery rehearsal before changing flags (recommended when a
cable is available):** with WP disabled, verify the host can actually write
`WP_RO` over SuzyQ by rewriting the original `GBB` region with identical bytes,
then read it back. On the host, substitute the actual path where you copied
`navi-spi-full-1.bin`:

```bash
# On the host (AP will be reset while flashing):
BACKUP_BIN=/path/to/copied/navi-firmware-.../navi-spi-full-1.bin
sudo flashrom -p raiden_debug_spi:target=AP \
  --fmap-file "$BACKUP_BIN" -i GBB -w "$BACKUP_BIN"
sudo flashrom -p raiden_debug_spi:target=AP -r /tmp/navi-ccd-writeback.bin
cmp -n 4194304 "$BACKUP_BIN" /tmp/navi-ccd-writeback.bin
```

If this fails (e.g., write-protect error or readback mismatch), stop and fix
the CCD/WP/recovery path before writing any changed GBB. The rehearsal leaves
the GBB contents unchanged. If a WP error occurs while flashing from the host,
check CCD state/open from the GSC console (`ccd`, `ccd open`, `wp disable`) or
use `futility flash --ccd_without_servod --wp-disable` from a host with
ChromiumOS futility, then retry. After the AP reset, boot back into ChromeOS
and re-check `gsctool -a -w` / `futility flash --wp-status`; disable WP again
for the final write if the reset re-enabled either layer.

**No-cable internal rehearsal:** instead of the host rehearsal above, write the
original (unchanged) flags through ChromeOS and verify readback:

```bash
ORIG_FLAGS=$(futility gbb --flags "$BACKUP_DIR/navi-spi-full-1.bin" | awk '{print $2}')
echo "original flags: $ORIG_FLAGS"
futility gbb --flash --flags="$ORIG_FLAGS"
sudo futility read -p host "$BACKUP_DIR/navi-spi-rehearsal.bin"
cmp -l "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-rehearsal.bin"
```

Expect zero differences, or only `RW_NVRAM` differences if state changed. Then
cold-boot once to prove the internal path still boots, re-verify/disable WP if
necessary, and only then write `0x19` in Part F.

## Part F — Write the flags in ChromeOS and restore protection

With WP disabled and back in ChromeOS:

```bash
futility gbb --flash --flags=0x19
```

`futility gbb --flash` reads the FMAP + GBB, rewrites only the `GBB` region, and
refuses if write protection is still enabled. Then read back and verify:

```bash
sudo futility read -p host "$BACKUP_DIR/navi-spi-after.bin"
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
- SuzyQ CCD read still matches `WP_RO`.

## Rollback / brick recovery

Keep the original `navi-spi-full-1.bin` (and its SHA-256) until the change has
been validated for a while and the user no longer needs the modified flags.

### AP still boots (ChromeOS/Linux or recovery shell)

Disable WP as in Part E, then restore either the original GBB flags or the
complete backup:

```bash
# Restore original flags only (use the exact value from gbb-flags-before.txt;
# for this device it is 0x0):
sudo futility gbb --flash --flags=0x0

# Or restore the complete original flash image:
sudo flashrom -p host -w "$BACKUP_DIR/navi-spi-full-1.bin"
```

For the full restore use the programmer matching the booted environment
(`-p host` in ChromeOS, `-p linux_mtd` in Linux with `/dev/mtd0`). Then
re-enable SW WP with `futility flash --wp-enable` and restore HW WP with
`gsctool -a -w follow`.

### AP does not boot

1. **Temporary Ti50 RO-verification bypass (15 minutes):** hold Power, press
   Refresh/F2 twice, release Power; repeat the whole sequence a second time
   (the Chromebook clamshell sequence from the ChromiumOS 2023+ firmware-unlock
   guide). This temporarily disables RO firmware verification; it does not
   repair a corrupted RO image.
2. **Via SuzyQ/CCD from the host:**
   - Ensure `18d1:504a` enumerates. Open the GSC console on the lowest
     `/dev/ttyUSB*` (115200) and check `ccd`; if locked, run `ccd open` (allowed
     because `OpenNoDevMode`/`OpenFromUSB` are `Always`; press the power button
     when prompted) and `wp disable`.
   - If software WP is enabled, disable it over CCD using a ChromiumOS host
     tool: `futility flash --ccd_without_servod --wp-disable` (or equivalent
     `futility flash --programmer='raiden_debug_spi:target=AP' --wp-disable`).
   - Restore the whole original image:
     ```bash
     sudo flashrom -p raiden_debug_spi:target=AP -w "$BACKUP_DIR/navi-spi-full-1.bin"
     sudo flashrom -p raiden_debug_spi:target=AP -r /tmp/navi-restored.bin
     cmp -n 4194304 "$BACKUP_DIR/navi-spi-full-1.bin" /tmp/navi-restored.bin
     ```
   - Or restore only original GBB:
     ```bash
     sudo flashrom -p raiden_debug_spi:target=AP \
       --fmap-file "$BACKUP_DIR/navi-spi-full-1.bin" -i GBB \
       -w "$BACKUP_DIR/navi-spi-full-1.bin"
     ```
3. Reboot. If the device still does not boot after restoring original GBB,
   restore the full original image and check the Ti50 recovery/RO-verification
   state; a full original RO restore is the recovery target.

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
