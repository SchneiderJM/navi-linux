# Contributing

This is an unofficial, independent Navi (MT8196) bring-up project — casual
hobby work, not an upstream-supported product. Issues/PRs are welcome, but
please keep expectations modest.

- **Report issues here only.** Don't ping Collabora, Google, Lenovo,
  MediaTek, or upstream maintainers about this repo's scripts, images, local
  patches, or experiments. See [SUPPORT.md](SUPPORT.md).
- Don't commit secrets or big binaries: no `.env`, WiFi profiles,
  `arch-navi/overlay/private/`, firmware blobs, images, or kernel trees. See
  [docs/ASSETS.md](docs/ASSETS.md) for what stays local and where to get it.
- Docs live under `docs/` (root has `README.md`/`SUPPORT.md`). Run
  `./arch-navi/tools/check-docs.sh` and
  `./arch-navi/tools/check-public-repo.sh` if you touch things.
