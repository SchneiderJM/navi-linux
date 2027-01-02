#!/bin/bash
# Checks that can run on a clean public checkout with no local assets/images:
# shell/Python syntax, unit tests, docs layout, and absence of tracked secrets/
# binaries/generated blobs.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/../.." && pwd)"
cd "$ROOT"
FAIL=0
fail() { echo "FAIL $*" >&2; FAIL=$((FAIL+1)); }

echo "=== shell syntax ==="
while IFS= read -r -d '' f; do
  if head -c2 "$f" | grep -q '^#!'; then
    # shellcheck disable=SC1090
    bash -n "$f" || fail "bash syntax: $f"
  fi
done < <(git ls-files -z '*.sh' 2>/dev/null || find . -path ./.git -prune -o -name '*.sh' -print0)

echo "=== Python syntax/unit tests ==="
while IFS= read -r -d '' f; do
  python3 -m py_compile "$f" || fail "py_compile: $f"
done < <(git ls-files -z '*.py' 2>/dev/null)
python3 -m unittest discover -s arch-navi/userspace/tests -p 'test_*.py' >/tmp/navi-public-unittest.log 2>&1 \
  && cat /tmp/navi-public-unittest.log || { cat /tmp/navi-public-unittest.log; fail "python unit tests"; }

echo "=== tracked-file hygiene ==="
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  while IFS= read -r f; do
    case "$f" in
      .env|.env.*) [ "$f" = ".env.example" ] || fail "tracked env secret: $f" ;;
      *.nmconnection|*authorized_keys) fail "tracked private key/profile: $f" ;;
      work/*|external_artifacts/*|arch-navi/logs/*|arch-navi/arch-rootfs/rootfs/*|arch-navi/firmware/lib/*) fail "tracked ignored/generated path: $f" ;;
      *.img|*.btrfs|*.kpart|*.dtb|*.bin|*.fw|*.tar.gz) fail "tracked binary/generated asset: $f" ;;
    esac
    if [ -f "$f" ] && [ "$(head -c4 "$f" | od -An -tx1 2>/dev/null | tr -d ' \n')" = "7f454c46" ]; then
      fail "tracked ELF binary: $f"
    fi
  done < <(git ls-files)
else
  echo "not a git checkout; skipping tracked-file audit"
fi

for p in README.md SUPPORT.md CONTRIBUTING.md \
  .env.example docs/BUILDING.md docs/ASSETS.md docs/FINGERPRINT.md \
  arch-navi/tools/build-kernel.sh arch-navi/tools/fetch-arch-rootfs.sh \
  arch-navi/tools/fetch-firmware.sh arch-navi/tools/render-daily-driver-readiness.py \
  arch-navi/arch-rootfs/build-live-image.sh \
  arch-navi/tools/build-navi-installer.sh arch-navi/tools/preflight-live.sh \
  arch-navi/tools/flash-navi-live-image.sh arch-navi/tools/verify-navi-live-usb.sh \
  arch-navi/installer/navi-installer.cpp arch-navi/installer/install-backend.py \
  arch-navi/installer/README.md arch-navi/overlay-live/README.md \
  arch-navi/userspace/tests/test_install_backend.py \
  arch-navi/overlay/files/etc/pam.d/sddm arch-navi/overlay/files/etc/sddm.conf.d/10-navi.conf; do
  [ -e "$p" ] || fail "missing required public file: $p"
done
[ -d .github/ISSUE_TEMPLATE ] || fail "missing .github/ISSUE_TEMPLATE"

if [ "$FAIL" -eq 0 ]; then echo "OK: public repo checks passed"; else echo "PUBLIC REPO CHECKS FAILED ($FAIL)" >&2; exit 1; fi
