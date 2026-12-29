# Support and bug reports

This is an **unofficial, independent** Navi (MT8196) Linux bring-up project.
It is not affiliated with, sponsored by, or endorsed by Google, Lenovo,
MediaTek, Collabora, or upstream Linux kernel maintainers.

## Report issues here only

Please open an issue in this repository for problems with:

- scripts, image build/flash/preflight tooling, or documentation here
- local kernel patches in this repository's patch series
- Arch/KDE or Debian bring-up configuration from this repository

Do **not** email, ping, cc, or open upstream/Collabora bug reports about this
repository's images, scripts, local patches, or hardware experiments. Those
people did not produce or support this repository; contacting them about it
wastes their time. If you are independently working upstream, use normal
upstream channels for upstream-only issues and do not cite this repository as
their issue tracker.

## Before filing an issue

- State the image/kernel build, hardware (Navi SKU5), and exact command used.
- Attach relevant logs (`dmesg`, `journalctl -b`, script output), not secrets.
- Remove WiFi keys, serial numbers, VPD contents, and personal identifiers.
- Remember: experimental hardware bring-up, no warranty; never modify
  firmware/SPI, GBB flags, VPD, or ChromeOS recovery partitions. Keep a recovery
  USB. See `README.md` and `CHECKPOINT.md` before flashing.
