#!/bin/bash
# Check kernel tree cleanliness, metadata/artifact sync, parent/arch copy sync,
# and patch-series correspondence (ignoring trailing git format-patch version
# signature). Baseline comes from arch-navi/kernel/kernel-baseline; the expected
# commit count is derived from the patch series / UPSTREAM_STATUS table, and the
# expected code diff must match the recorded kernel-source.patch.
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PROJECT="$(cd "$ROOT/.." && pwd)"
K="${1:-$ROOT/kernel/linux-mtk-wip}"
BASELINE="f767ef494187f094c484e73756e1e54b49d86a6d"
EXPECTED_COUNT=31
EXPECTED_DIFF_SHA="1ad055d6184b6e6db00e436f53773d91860d49eb95a905c00f3a1328102ed564"
PARENT="$PROJECT/linux-mtk-wip"
FAIL=0
fail() { echo "FAIL $*" >&2; FAIL=$((FAIL+1)); }
[ -d "$K/.git" ] || { echo "ERROR: not a git tree: $K" >&2; exit 1; }

head_sha="$(git -C "$K" rev-parse HEAD)"
branch="$(git -C "$K" branch --show-current)"
[ "$branch" = "audio_bringup" ] || fail "branch is '$branch' (expected audio_bringup)"
[ -z "$(git -C "$K" status --porcelain)" ] || fail "kernel tree not clean"
count="$(git -C "$K" rev-list --count "$BASELINE..HEAD")"
[ "$count" -gt 0 ] || fail "no commits on top of baseline $BASELINE"
code_diff="$(git -C "$K" diff "$BASELINE"..HEAD | sha256sum | awk '{print $1}')"

# Metadata/build record sync
manifest_patch="$ROOT/kernel/wip95-build/kernel-source.patch"
[ -f "$manifest_patch" ] && [ "$(sha256sum "$manifest_patch" | awk '{print $1}')" = "$code_diff" ] || fail "wip95-build/kernel-source.patch does not match branch diff"
if [ -f "$PROJECT/work/builds/wip95/kernel-source.patch" ]; then
  psha="$(sha256sum "$PROJECT/work/builds/wip95/kernel-source.patch" | awk '{print $1}')"
  [ "$psha" = "$code_diff" ] || fail "work/builds/wip95/kernel-source.patch does not match branch diff"
fi
[ "$(sha256sum "$ROOT/kernel/kernel.config-wip95" | awk '{print $1}')" = "$(sha256sum "$ROOT/kernel/wip95-build/kernel.config" | awk '{print $1}')" ] || fail "kernel.config-wip95 differs from wip95-build/kernel.config"

# Parent copy sync
if [ -d "$PARENT/.git" ]; then
  phead="$(git -C "$PARENT" rev-parse HEAD)"
  [ "$phead" = "$head_sha" ] || fail "parent linux-mtk-wip HEAD $phead != arch copy $head_sha"
  [ -z "$(git -C "$PARENT" status --porcelain)" ] || fail "parent kernel tree not clean"
fi

# Patch series correspondence (normalize trailing git signature)
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
git -C "$K" format-patch -o "$TMP/gen" "$BASELINE..HEAD" >/dev/null
norm() {
  python3 - "$1" <<'PY'
import sys, re
s=open(sys.argv[1],encoding='utf-8',errors='replace').read()
s=re.sub(r'\n-- \n[^\n]*\n*$', '\n', s)
sys.stdout.write(s)
PY
}
for series in "$ROOT/kernel/patch-series-audio_bringup" "$PROJECT/work/patch-series-audio_bringup"; do
  [ -d "$series" ] || continue
  n=$(ls "$series"/*.patch 2>/dev/null | wc -l)
  [ "$n" = "$count" ] || fail "$series has $n patches (git has $count commits $BASELINE..HEAD)"
  for g in "$TMP/gen"/*.patch; do
    b="$(basename "$g")"
    [ -f "$series/$b" ] || { fail "$series missing $b"; continue; }
    if ! diff -q <(norm "$g") <(norm "$series/$b") >/dev/null; then
      fail "$series/$b content differs from current git commit"
    fi
  done
done

# Upstream status table has one row per commit
UST="$ROOT/kernel/UPSTREAM_STATUS.md"
[ -f "$UST" ] || fail "missing $UST"
rows=$(grep -cE '^\| [0-9]{2} \|' "$UST" || true)
[ "$rows" = "$count" ] || fail "UPSTREAM_STATUS.md rows=$rows != git commit count $count"

if [ "$FAIL" -ne 0 ]; then exit 1; fi
echo "OK: kernel HEAD $head_sha branch $branch ($count commits, diff $code_diff); config/patches/upstream table synced."
