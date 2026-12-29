# Canonical Navi FIT/image source inputs

These are the canonical image inputs for the build scripts. Text
ITS/cmdline files are tracked; `bootloader.bin` is **local-only/gitignored**
and must be supplied before building. Keep tracked text inputs in sync with the
current source tree/DTS and docs.

- `navi.its` — FIT template (kernel-1, dtb-sku{0,1,2,5}, ramdisk-1)
- `navi-debug.cmdline` — kernel command line written into the vboot kpart
- `bootloader.bin` — vboot bootloader stub (**local-only/gitignored**; not in
  repo or git history. Supply your own locally before building, e.g. from the
  vboot/depthcharge tooling/package for your system).

Kernel Image/DTBs are built from `linux-mtk-wip`; initrd is packed from
`work/fixed-debug-initrd`; rootfs/bootpart base images are
`work/navi-debian-display17.img` / `work/bootpart-display17.img`.

- `navi-kexec.cmdline` — clean command line used when testing raw Image via
  `work/kexec-navi.sh` (no `cros_secure`/duplicate `arm64.nomte`; same root and
  cpuidle/debug options). kexec-tools must be installed in the Navi rootfs
  (`/sbin/kexec`; currently installed in the wip54/55 dev rootfs; capture in a
  rootfs snapshot or provisioning script for reproducible images).
