#!/bin/bash
# Validate documentation layout, links, stale terms, and current artifact refs.
# Usage: check-docs.sh
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$(cd "$ROOT/.." && pwd)"
DOCS=(
  ARCH_KDE.md BATTERY_CHARGE_LIMIT.md CHECKPOINT.md
  COLLABORA_STATUS_AUDIT.md collabora_status.md
  daily_driver_readiness.md daily_driver_readiness.html
  DISPLAY_BRINGUP.md DOCUMENT_AUDIT_INSTRUCTIONS.md FINGERPRINT.md
  HANDOFF_NEXT.md KERNEL_PATCHES.md NAVI_BRINGUP.md REMAINING_WORK.md
  SUSPEND_RESEARCH.md UFS_MIGRATION_PLAN.md UPDATE_ROLLBACK_PLAN.md
)
FAIL=0
for f in "${DOCS[@]}"; do
  [ -f "$PROJECT/docs/$f" ] || { echo "FAIL missing doc: docs/$f"; FAIL=1; }
done
for f in README.md SUPPORT.md CONTRIBUTING.md; do
  [ -f "$PROJECT/$f" ] || { echo "FAIL missing root doc: $f"; FAIL=1; }
done

# Stale-status terms that must not reappear in active docs
STALE=(
  'wip80–wip93' 'wip80-wip93' 'wip93 remains latest' 'defaults to wip93'
  'verifies wip93' 'wip95 full-flash validation pending'
  'full-flash validation pending'
  'no full desktop session yet' 'full desktop is not implemented'
  'images wip80–wip93' '81c353c2'
  'work/navi-debian-wip84.img' 'work/navi-debian-wip88.img'
  'work/navi-debian-wip93.img' 'work/navi-debian-wip80.img'
  'hardware boot pending' 'NOT YET HARDWARE-BOOTED' 'not yet hardware-booted'
  '97 Navi-required' '97 symbols' '~1,083' '1,083 `=m`'
  'arch-navi/docs' 'rootfs still on USB btrfs' 'no internal writes yet'
  'Internal UFS rootfs still not done' 'Internal UFS migration and update/rollback workflow are planned'
)
for term in "${STALE[@]}"; do
  if grep -nF -- "$term" "$PROJECT"/docs/*.md "$PROJECT/README.md" "$PROJECT/SUPPORT.md" >/tmp/navi-doc-stale-hit 2>/dev/null; then
    echo "FAIL stale term '$term':"; cat /tmp/navi-doc-stale-hit; FAIL=1
  fi
done

# Tracked source inputs referenced by docs must exist in a clean checkout.
for p in \
  README.md SUPPORT.md CONTRIBUTING.md .env.example \
  docs/BUILDING.md docs/ASSETS.md docs/CHECKPOINT.md docs/FINGERPRINT.md \
  docs/KERNEL_PATCHES.md docs/ARCH_KDE.md dev_mode_tweaks/README.md \
  arch-navi/arch-rootfs/build-arch-image.sh \
  arch-navi/arch-rootfs/bootstrap-arch-rootfs.sh \
  arch-navi/arch-rootfs/apply-arch-overlay.sh \
  arch-navi/arch-rootfs/navi-arch-manifest.env \
  arch-navi/arch-rootfs/build-live-image.sh \
  arch-navi/arch-rootfs/navi-live-manifest.env \
  arch-navi/boot/image-src/navi-arch-live.cmdline \
  arch-navi/installer/README.md arch-navi/installer/install-backend.py \
  arch-navi/installer/navi-installer.cpp \
  arch-navi/overlay-live/README.md \
  arch-navi/overlay-live/files/etc/sddm.conf.d/20-live.conf \
  arch-navi/tools/build-navi-installer.sh \
  arch-navi/tools/flash-navi-live-image.sh \
  arch-navi/tools/verify-navi-live-usb.sh \
  arch-navi/tools/preflight-live.sh \
  arch-navi/userspace/tests/test_install_backend.py \
  arch-navi/tools/preflight-arch.sh arch-navi/tools/check-navi-config.sh \
  arch-navi/tools/check-kernel.sh arch-navi/tools/check-docs.sh \
  arch-navi/tools/render-daily-driver-readiness.py \
  arch-navi/tools/build-kernel.sh arch-navi/tools/fetch-arch-rootfs.sh \
  arch-navi/tools/fetch-firmware.sh arch-navi/tools/check-build-inputs.sh \
  arch-navi/tools/check-public-repo.sh CONTRIBUTING.md \
  arch-navi/packages/libfprint-crfpmoc/build-in-rootfs.sh \
  arch-navi/kernel/UPSTREAM_STATUS.md arch-navi/kernel/kernel-baseline \
  arch-navi/kernel/kernel-release arch-navi/kernel/kernel.config-wip95 \
  arch-navi/overlay/README.md arch-navi/overlay/files/etc/pam.d/sddm \
  arch-navi/overlay/files/etc/sddm.conf.d/10-navi.conf \
  arch-navi/firmware/README.md arch-navi/boot/initrd/README.md \
  arch-navi/boot/image-src/README.md; do
  [ -e "$PROJECT/$p" ] || { echo "FAIL referenced current path missing: $p"; FAIL=1; }
done

# Check relative Markdown links in public docs resolve.
python3 - "$PROJECT" <<'PYCHK' || FAIL=1
import re, sys
from pathlib import Path
root = Path(sys.argv[1])
files = [root/"README.md", root/"SUPPORT.md", root/"CONTRIBUTING.md"]
files += sorted((root/"docs").glob("*.md"))
files += [root/"arch-navi"/"README.md", root/"arch-navi"/"overlay"/"README.md"]
files += [root/"dev_mode_tweaks"/"README.md"]
link_re = re.compile(r'!?\[[^\]]*\]\(([^)]+)\)')
bad = 0
for f in files:
    if not f.exists():
        continue
    for m in link_re.finditer(f.read_text()):
        target = m.group(1).strip().split('#',1)[0].strip()
        if not target or '://' in target or target.startswith(('mailto:', '#')):
            continue
        if target.startswith('<') and target.endswith('>'):
            target = target[1:-1]
        resolved = (f.parent / target).resolve()
        if not resolved.exists():
            print(f"FAIL broken link in {f.relative_to(root)}: {m.group(1)}")
            bad = 1
sys.exit(bad)
PYCHK

# If local build artifacts exist, verify manifest/current hashes mentioned in docs.
if [ -f "$ROOT/arch-rootfs/navi-arch-manifest.env" ] && [ -f "$ROOT/arch-rootfs/navi-arch-kde.img" ]; then
  # shellcheck disable=SC1091
  . "$ROOT/arch-rootfs/navi-arch-manifest.env"
  actual="$(sha256sum "$ROOT/arch-rootfs/navi-arch-kde.img" | awk '{print $1}')"
  [ "$actual" = "$IMAGE_SHA256" ] || { echo "FAIL manifest IMAGE_SHA256 mismatch (actual $actual)"; FAIL=1; }
  for f in docs/ARCH_KDE.md docs/CHECKPOINT.md docs/HANDOFF_NEXT.md docs/NAVI_BRINGUP.md; do
    grep -qF "$actual" "$PROJECT/$f" || { echo "FAIL $f missing current image sha256"; FAIL=1; }
  done
fi

if [ -f "$ROOT/arch-rootfs/navi-live-manifest.env" ] && [ -f "$ROOT/arch-rootfs/navi-live.img" ]; then
  # shellcheck disable=SC1091
  . "$ROOT/arch-rootfs/navi-live-manifest.env"
  live_actual="$(sha256sum "$ROOT/arch-rootfs/navi-live.img" | awk '{print $1}')"
  [ "$live_actual" = "$IMAGE_SHA256" ] || { echo "FAIL live manifest IMAGE_SHA256 mismatch (actual $live_actual)"; FAIL=1; }
  for f in docs/ARCH_KDE.md docs/CHECKPOINT.md docs/HANDOFF_NEXT.md docs/NAVI_BRINGUP.md; do
    grep -qF "$live_actual" "$PROJECT/$f" || { echo "FAIL $f missing live image sha256"; FAIL=1; }
  done
fi

if [ "$FAIL" -eq 0 ]; then echo "OK: docs layout, links, stale terms, and current artifact refs valid."; else exit 1; fi
