# wip95 build record (historical Debian checkpoint + current Arch config)

- `manifest.txt`, `git-head.txt`, `kernel-source.patch` are the Debian wip95
  image build record (kernel source diff unchanged; 27 commits, same diff hash).
- `kernel.config` is kept in sync with `../kernel.config-wip95` for the current
  Arch cleanup config (FUSE/CUSE/overlayfs built-in), so it differs from the
  historical wip95 Debian manifest/config. Debian wip95 image/Image hashes are
  in `work/builds/wip95/` and `CHECKPOINT.md`.
