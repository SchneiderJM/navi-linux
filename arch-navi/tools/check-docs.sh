#!/bin/bash
# Keep canonical top-level docs mirrored in arch-navi/docs and check for stale
# status terms/artifact references. Usage: check-docs.sh [--sync]
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$(cd "$ROOT/.." && pwd)"
SYNC=0
[ "${1:-}" = "--sync" ] && SYNC=1
DOCS=(
  README.md SUPPORT.md
  CHECKPOINT.md NAVI_BRINGUP.md HANDOFF_NEXT.md REMAINING_WORK.md
  KERNEL_PATCHES.md BATTERY_CHARGE_LIMIT.md DISPLAY_BRINGUP.md
  SUSPEND_RESEARCH.md COLLABORA_STATUS_AUDIT.md collabora_status.md
  daily_driver_readiness.md daily_driver_readiness.html
  DOCUMENT_AUDIT_INSTRUCTIONS.md UFS_MIGRATION_PLAN.md
  UPDATE_ROLLBACK_PLAN.md
)
mkdir -p "$ROOT/docs"
if [ "$SYNC" = "1" ]; then
  for f in "${DOCS[@]}"; do cp -a "$PROJECT/$f" "$ROOT/docs/$f"; done
  cp -a "$ROOT/ARCH_KDE.md" "$ROOT/docs/ARCH_KDE.md"
  echo "Synced top-level docs -> $ROOT/docs"
  exit 0
fi
FAIL=0
for f in "${DOCS[@]}"; do
  if [ ! -f "$PROJECT/$f" ]; then echo "FAIL missing canonical doc: $f"; FAIL=1; continue; fi
  if [ ! -f "$ROOT/docs/$f" ]; then echo "FAIL missing mirror doc: arch-navi/docs/$f"; FAIL=1; continue; fi
  if ! cmp -s "$PROJECT/$f" "$ROOT/docs/$f"; then echo "FAIL mirror differs: $f (run check-docs.sh --sync)"; FAIL=1; fi
done
if ! cmp -s "$ROOT/ARCH_KDE.md" "$ROOT/docs/ARCH_KDE.md"; then echo "FAIL arch-navi/docs/ARCH_KDE.md differs from arch-navi/ARCH_KDE.md"; FAIL=1; fi

# Stale-status terms that must not reappear in active docs
STALE=(
  'wip80–wip93' 'wip80-wip93' 'wip93 remains latest' 'defaults to wip93'
  'verifies wip93' 'wip95 full-flash validation pending'
  'wip95 full-flash validation pending' 'full-flash validation pending'
  'no full desktop session yet' 'full desktop is not implemented'
  'images wip80–wip93' '81c353c2'
  'work/navi-debian-wip84.img' 'work/navi-debian-wip88.img'
  'work/navi-debian-wip93.img' 'work/navi-debian-wip80.img'
  'hardware boot pending' 'NOT YET HARDWARE-BOOTED' 'not yet hardware-booted'
  '97 Navi-required' '97 symbols' '~1,083' '1,083 `=m`'
)
for term in "${STALE[@]}"; do
  if grep -nF -- "$term" "$PROJECT"/*.md >/tmp/navi-doc-stale-hit 2>/dev/null; then
    echo "FAIL stale term '$term':"; cat /tmp/navi-doc-stale-hit; FAIL=1
  fi
done

# Key current artifact references
for p in \
  work/navi-debian-wip95.img work/navi-debian-provisioned-base.img \
  work/rootfs-snapshot-wip95.btrfs work/builds/wip95/manifest.txt \
  work/logs-wip95-fullflash-validation/notes.md \
  arch-navi/arch-rootfs/navi-arch-kde.img \
  arch-navi/arch-rootfs/navi-arch-manifest.env \
  arch-navi/tools/preflight-arch.sh arch-navi/tools/check-navi-config.sh \
  arch-navi/kernel/UPSTREAM_STATUS.md arch-navi/overlay/README.md \
  arch-navi/kernel/kernel-baseline arch-navi/kernel/kernel-release \
  arch-navi/tools/refresh-kernel-metadata.sh \
  arch-navi/tools/update-usb-kernel.sh \
  UFS_MIGRATION_PLAN.md UPDATE_ROLLBACK_PLAN.md; do
  [ -e "$PROJECT/$p" ] || { echo "FAIL referenced current path missing: $p"; FAIL=1; }
done
# Manifest hash mentioned in ARCH_KDE/CHECKPOINT should match current image
if [ -f "$ROOT/arch-rootfs/navi-arch-manifest.env" ]; then
  # shellcheck disable=SC1091
  . "$ROOT/arch-rootfs/navi-arch-manifest.env"
  actual="$(sha256sum "$ROOT/arch-rootfs/navi-arch-kde.img" | awk '{print $1}')"
  [ "$actual" = "$IMAGE_SHA256" ] || { echo "FAIL manifest IMAGE_SHA256 mismatch (actual $actual)"; FAIL=1; }
  grep -qF "$actual" "$ROOT/ARCH_KDE.md" || { echo "FAIL ARCH_KDE.md missing current image sha256"; FAIL=1; }
  grep -qF "$actual" "$PROJECT/CHECKPOINT.md" || { echo "FAIL CHECKPOINT.md missing current image sha256"; FAIL=1; }
  grep -qF "$actual" "$PROJECT/HANDOFF_NEXT.md" || { echo "FAIL HANDOFF_NEXT.md missing current image sha256"; FAIL=1; }
  grep -qF "$actual" "$PROJECT/NAVI_BRINGUP.md" || { echo "FAIL NAVI_BRINGUP.md missing current image sha256"; FAIL=1; }
fi
if [ "$FAIL" -eq 0 ]; then echo "OK: docs mirror synced, no stale terms, current artifact refs/hashes valid."; else exit 1; fi
