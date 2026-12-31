# wip95 build record (historical Debian checkpoint + current Arch config)

- `manifest.txt`, `git-head.txt`, `kernel-source.patch` are the Debian wip95
  image build record (kernel source diff unchanged; 27 commits, same diff hash).
- `kernel.config` is kept in sync with `../kernel.config-wip95` for the current
  Arch config (FUSE/CUSE/overlayfs built-in + 2026-12-28 `CONFIG_BT_RFCOMM=y`
  and `CONFIG_INPUT_UINPUT=y`, 102 asserted built-ins), so it differs from the
  historical wip95 Debian manifest/config. `kernel-source.patch` is synced to
  the current `audio_bringup` 31-commit diff (including #28 VCP register-offset
  fix, #29 EXDMA runtime PM, #30 Rauru I2S3 off-state bias fix, and #31 lazy CMDQ slot allocation) as required by `check-kernel.sh`, while
  `manifest.txt`/image payloads
  remain the historical 27-commit wip95 Debian build record. Debian wip95
  image/Image hashes are in `work/builds/wip95/` and `docs/CHECKPOINT.md`.
