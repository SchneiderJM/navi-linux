# Navi dev-mode tweaks

Applied from a ChromeOS developer shell (`Ctrl+Alt+Right-arrow`/F2 →
`chronos` → `sudo -s`). Navi is a Ti50 device; CCD/SuzyQ recovery is enabled
before touching GBB.

## Flags

Current GBB flags: `0x00000000`. Add these three (target `0x00000019`, preserve
any other existing bits):

| Flag | Value | Effect |
|---|---|---|
| `VB2_GBB_FLAG_DEV_SCREEN_SHORT_DELAY` | `0x00000001` | Dev screen delay 30 s → 2 s; skips the 20 s/20.5 s beeps. |
| `VB2_GBB_FLAG_FORCE_DEV_SWITCH_ON` | `0x00000008` | Forces dev mode; lock/to-normal wipe action is rejected. |
| `VB2_GBB_FLAG_FORCE_DEV_BOOT_USB` | `0x00000010` | Allows USB boot even if `dev_boot_usb=0`. |

A 2 s dev screen remains. `GBB` is inside `WP_RO` at `0x003f3000` (flags byte
`0x003f300c`), so Ti50 `AllowUnverifiedRo` and WP disable are required.

## Step 1 — Backups

Save to an actually mounted external drive (check `ls /media/removable`), not
an unmounted `/media/removable/BACKUP` directory.

```bash
BACKUP_DIR=/media/removable/<USB_LABEL>/navi-firmware-$(date +%Y%m%d-%H%M%S)
mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"

futility read "$BACKUP_DIR/navi-spi-full-1.bin"
futility read "$BACKUP_DIR/navi-spi-full-2.bin"
ls -l "$BACKUP_DIR"/navi-spi-full-*.bin   # both 8388608 bytes
cmp "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-full-2.bin"
sha256sum "$BACKUP_DIR"/navi-spi-full-*.bin | tee "$BACKUP_DIR/spi-sha256.txt"

cp /sys/firmware/vpd/ro_raw "$BACKUP_DIR/vpd-ro.bin"
cp /sys/firmware/vpd/rw_raw "$BACKUP_DIR/vpd-rw.bin"
sha256sum "$BACKUP_DIR"/vpd-*.bin | tee "$BACKUP_DIR/vpd-sha256.txt"

{
  date -u
  crossystem
  echo '--- gsctool -a -f ---'; gsctool -a -f
  echo '--- gsctool -a -I ---'; gsctool -a -I
  echo '--- gsctool -a -w ---'; gsctool -a -w
  echo '--- futility flash --wp-status ---'; futility flash --wp-status
  echo '--- GBB flags ---'; futility gbb --flags --explicit "$BACKUP_DIR/navi-spi-full-1.bin"
} 2>&1 | tee "$BACKUP_DIR/pre-change-state.txt"
```

Copy `$BACKUP_DIR` to the host. Keep it private (it contains device VPD) and
never commit it. If `futility read` fails, try `futility read -p internal ...`;
from Arch USB `/dev/mtd0` is readable with `cat`/`dd`.

## Step 2 — Enable the SuzyQ/CCD recovery path

Use real developer mode (`crossystem mainfw_type` should be `developer`). No
SuzyQ is needed for these commands.

```bash
gsctool -a -o          # open CCD; follow power-button prompts
```

Opening CCD forgets developer mode and may reboot/loop: re-enter developer mode
(Esc + Refresh/F2 + Power, then Ctrl+D, Enter), get back to VT2 root, and
verify CCD state is Opened:

```bash
gsctool -a -I
gsctool -a -I AllowUnverifiedRo:always
gsctool -a -I OverrideWP:always
gsctool -a -I          # confirm those two show Always
```

Ti50 only allows those two capability changes through the AP/TPM path;
`FlashAP`, `FlashEC`, `OpenNoDevMode`, and `OpenFromUSB` return
`Got error 7(NotAllowed)` via `gsctool`. Set those four from the GSC console
over SuzyQ (lowest `/dev/ttyUSB*`, 115200 baud) while CCD is open:

```text
(gsc) ccd set FlashAP Always
(gsc) ccd set FlashEC Always
(gsc) ccd set OpenNoDevMode Always
(gsc) ccd set OpenFromUSB Always
(gsc) ccd
```

Without a SuzyQ they remain at `IfOpened`: once CCD is opened they allow
flashing, but reopening CCD from the GSC console after AP brick/power loss
requires the battery-disconnect bypass rather than `OpenNoDevMode`/`OpenFromUSB`.
`AllowUnverifiedRo:always` is required because Ti50 AP RO verification requires
GBB flags to be zero (the GSCVD range hash zeroes the flags field, but the
embedded verifier still fails on nonzero flags). Cold power-off/power-on and
re-check `gsctool -a -I` shows the persistent capabilities (`AllowUnverifiedRo`
and `OverrideWP` as `Always`).

## Step 3 — Disable WP, write flags, restore WP

Confirm USB is the default dev boot target, then disable both WP layers:

```bash
crossystem dev_default_boot
crossystem dev_boot_usb
# if needed: crossystem dev_default_boot=usb; crossystem dev_boot_usb=1

gsctool -a -w disable
futility flash --wp-disable
gsctool -a -w
futility flash --wp-status   # both should show WP disabled
```

Optional sanity check of the candidate (expect only one changed byte at
`0x003f300c`):

```bash
cp "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-candidate.bin"
futility gbb --set --flags=0x19 "$BACKUP_DIR/navi-spi-candidate.bin"
futility gbb --flags --explicit "$BACKUP_DIR/navi-spi-candidate.bin"
cmp -l "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-candidate.bin"
```

Write the GBB region, verify readback, and restore write protection:

```bash
futility gbb --flash --flags=0x19
futility read "$BACKUP_DIR/navi-spi-after.bin"
futility gbb --flags --explicit "$BACKUP_DIR/navi-spi-after.bin"
cmp -l "$BACKUP_DIR/navi-spi-full-1.bin" "$BACKUP_DIR/navi-spi-after.bin"

futility flash --wp-enable
gsctool -a -w follow
futility flash --wp-status
gsctool -a -w
```

`cmp -l` should show the flags byte at `0x003f300c` (plus only `RW_NVRAM`
changes in `0x00579000`–`0x0057afff` if ChromeOS updated state). If anything
else changed, restore the backup before rebooting. After a cold boot: 2 s dev
screen, no 20 s beeps, default boots Arch USB, and `gsctool -a -I` still shows
the recovery capabilities as `Always`.

## Step 4 — Restore if RO firmware is broken

### AP still boots

Disable WP (`gsctool -a -w disable`, `futility flash --wp-disable`) and restore
original flags or the full backup, then re-enable both WP layers:

```bash
futility gbb --flash --flags=0x0
# or full image restore:
flashrom -p internal -w "$BACKUP_DIR/navi-spi-full-1.bin"

futility flash --wp-enable
gsctool -a -w follow
```

### AP does not boot (SuzyQ/CCD recovery)

1. Ti50 temporary RO-verification bypass (15 min): hold Power, press
   Refresh/F2 twice, release Power; repeat the whole sequence once.
2. Connect SuzyQ/Servo v4 (Navi charged; SuzyQ cannot charge). Host should show
   `18d1:504a`.
3. Open the GSC console on the lowest `/dev/ttyUSB*` at 115200 baud:
   `ccd`; if locked, `ccd open` (press power button when prompted), then
   `wp disable`. If detection is flaky: `rddkeepalive enable`.
4. From a host with ChromiumOS futility, disable software WP:
   `futility flash --ccd_without_servod --wp-disable`.
5. Restore and verify:

```bash
flashrom -p raiden_debug_spi:target=AP -r /tmp/navi-rescue-current.bin
flashrom -p raiden_debug_spi:target=AP -w "$BACKUP_DIR/navi-spi-full-1.bin"
flashrom -p raiden_debug_spi:target=AP -r /tmp/navi-restored.bin
cmp -n 4194304 "$BACKUP_DIR/navi-spi-full-1.bin" /tmp/navi-restored.bin
```

Reboot. Only after restoring original RO, optionally reset CCD capabilities:

```bash
gsctool -a -I AllowUnverifiedRo:default
gsctool -a -I OverrideWP:default
gsctool -a -I FlashAP:default
gsctool -a -I FlashEC:default
gsctool -a -I OpenNoDevMode:default
gsctool -a -I OpenFromUSB:default
```
