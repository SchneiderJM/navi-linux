# Documentation audit instructions

Use this checklist whenever asked to audit/refresh the Navi project docs.
Goal: active docs should be **current-state references**, not journals; every
fact should have one clear home, and historical detail should stay recoverable
without cluttering current docs.

## 1. Inventory and define scopes first

List active docs and line counts (`ls -lh docs/*.md README.md SUPPORT.md`, `wc -l docs/*.md README.md SUPPORT.md`).
Check that each file has one job; merge/trim overlap:

| File | Scope |
|---|---|
| `../README.md` | Public entry point, unofficial-project disclaimer, issue-reporting policy, doc map, safety warning |
| `../SUPPORT.md` | Issue-reporting scope and explicit "do not contact Collabora/upstream" guidance |
| `docs/NAVI_BRINGUP.md` | Entry point: current image/state, hardware scope, feature summary, build/flash/device workflow, paths, doc map |
| `docs/REMAINING_WORK.md` | Prioritized open work, deferred items, completed/known limitations, constraints |
| `docs/daily_driver_readiness.md` | Daily-driver feature matrix: every laptop feature with status (Working/Partial/Untested/Not implemented/Deferred/N/A) and short note |
| `docs/SUSPEND_RESEARCH.md` | s2idle technical reference: supported states, root cause, required commits, validation/soak, lid/touchpad/digitizer, remaining issues |
| `docs/DISPLAY_BRINGUP.md` | Display chain, DT facts, display commit list, external DP policy, remaining display work |
| `docs/COLLABORA_STATUS_AUDIT.md` | Navi-specific per-row Collabora audit and hardware N/A/blocked exceptions |
| `docs/collabora_status.md` | Upstream Collabora snapshot (reference only; do not contact them); keep its table intact, only update the short local Navi note |
| `docs/KERNEL_PATCHES.md` | Logical patch inventory, upstream-supersession checks, future patch workflow |
| `DOCUMENT_AUDIT_INSTRUCTIONS.md` | This process guide |
| `HANDOFF_NEXT.md` | Current next-session handoff/checklist and device/artifact state |
| `docs/BATTERY_CHARGE_LIMIT.md` | EC charge-control protocol, userspace service, future UI requirement |
| `docs/CHECKPOINT.md` | Validated checkpoint + artifact/pruning inventory |
| `docs/UFS_MIGRATION_PLAN.md` | Internal UFS install/live-installer state, partition/backup layout, validation and update/rollback notes |
| `docs/UPDATE_ROLLBACK_PLAN.md` | Update/rollback design, live installer build/flash, A/B kernel slots, backup matrix |
| `docs/FINGERPRINT.md` | ELAN/Nuvoton FPMCU stack, fprintd/libfprint-crfpmoc setup, live validation, limitations |
| `ARCH_KDE.md` | Arch ARM + KDE build, hashes, credentials/security, validation checklist |
| `arch-navi/README.md` | Self-contained Arch workspace layout |
| `arch-navi/installer/README.md` | Live installer GUI/backend protocol, target invariants and tests |
| `arch-navi/overlay-live/README.md` | Live-session-only overlay files (not installed target) |
| `arch-navi/kernel/UPSTREAM_STATUS.md` | Per-commit upstream classification/tracking table |

Do not duplicate detailed tables/logs across multiple docs; summarize in
`docs/NAVI_BRINGUP.md` and link to the specialized doc.

## 2. Archive old docs before rewriting

Never silently discard history. Before large rewrites:

```sh
mkdir -p work/archive/docs-<tag>/arch-navi work/archive/docs-<tag>/overlay
cp -a README.md SUPPORT.md CONTRIBUTING.md docs work/archive/docs-<tag>/
cp -a arch-navi/README.md work/archive/docs-<tag>/arch-navi/
cp -a arch-navi/overlay/README.md work/archive/docs-<tag>/overlay/
```

Also archive superseded patch splits/initrd scripts in `work/archive/`.
Point to the archive from `docs/NAVI_BRINGUP.md`; do not leave old journal content
in active docs.

## 3. Establish current truth from artifacts, not old prose

Collect the authoritative state before writing:

- Kernel git state: `git -C linux-mtk-wip status --short`,
  `git -C linux-mtk-wip branch --show-current`,
  `git -C linux-mtk-wip log --oneline <baseline>..HEAD`,
  `git -C linux-mtk-wip diff <baseline>..HEAD | sha256sum`.
- Latest manifest: `work/builds/<latest>/manifest.txt` and
  `kernel-source.patch`; confirm `git_diff_sha256` matches the branch diff.
- Image/base hashes and rootfs partition hash from manifest/docs; confirm
  referenced files exist.
- Patch inventory: `docs/KERNEL_PATCHES.md` + `arch-navi/kernel/patch-series-audio_bringup/` must match
  the git commits (`git log --reverse <baseline>..HEAD`).
- Device/current behavior: use existing logs (`work/logs-*`) and only run
  hardware checks if needed. Do not infer current behavior from old wip logs.
- Check build/provisioning scripts (`work/build-navi-image.sh`,
  `work/rootfs-provision/`, `arch-navi/arch-rootfs/build-arch-image.sh`,
  `arch-navi/overlay/`) for changed defaults/workflow.
- Check current image/config hashes and required-builtins count against
  `arch-navi/arch-rootfs/navi-arch-manifest.env`,
  `arch-navi/kernel/kernel.config-wip95` and
  `arch-navi/tools/check-navi-config.sh`.

Record a short current-truth list: branch/commits/diff sha, latest image
hashes, rootfs base, working features, hardware N/A/blocked items, suspend
status/soak, cleanup state, open work.

## 4. Rewrite/trim active docs

For each doc:

- Put a **scope sentence** at the top.
- Lead with current status and key facts; put open work in
  `docs/REMAINING_WORK.md`.
- Replace chronological “wipN did X” narratives with a short summary or a
  reference to archived logs; keep only milestones needed to explain current
  state.
- Remove stale image hashes, temporary diagnostic descriptions, old file
  counts, superseded workarounds, and old “current” snapshots from active
  sections.
- Keep exact technical facts that are needed to reproduce/debug: hashes,
  DT GPIOs/supplies/IRQs, kernel commit numbers, config flags, build/device
  commands, known caveats.
- Prefer tables/bullets over prose; avoid repeating the same status in
  multiple docs.
- Mark temporary workarounds clearly and keep them separate in the logical
  patch list.

## 5. Resolve contradictions and stale data

Search active docs for known stale terms/claims and fix every hit:

- old “current” branch/image/wip numbers, old delta file counts, old patch
  split counts
- `systemd.mask=suspend.target` as a current state
- old Elan probe-retry workaround as current (now 150 ms power-up delay)
- trackpad wake as currently working (disabled in wip80 for lid suspend)
- USB Gadget as an “integration gap” (hardware-blocked on Navi PS5511 hub)
- old wip54/wip52 baselines, temporary PSCI/SCMI/CM_MGR diagnostics, wip52
  idle-state override, debug initrd/OP-TEE/tee.bin, `CONFIG_I2C_GPIO=y`
- old display delta counts / temporary CMDQ bypass claims
- stale hashes, missing paths, or logs described as current

Cross-check counts and statuses between `docs/NAVI_BRINGUP.md`,
`docs/REMAINING_WORK.md`, `docs/SUSPEND_RESEARCH.md`, `docs/DISPLAY_BRINGUP.md`,
`docs/COLLABORA_STATUS_AUDIT.md`, `docs/collabora_status.md`, and `docs/KERNEL_PATCHES.md`.
For example: working/N/A/blocked counts, wip80 hashes, branch/commit count,
suspend soak figures, and pending validation items must agree.

## 6. Verify before finishing

- Check all paths mentioned in active docs exist (`work/...`, logs, bases,
  patch series, archive files).
- Verify hashes against the manifest/current files.
- **Keep companion previews in sync:** whenever `docs/daily_driver_readiness.md`
  changes, regenerate the colour-coded `docs/daily_driver_readiness.html` with
  `arch-navi/tools/render-daily-driver-readiness.py` (green=Working, yellow=Partial/
  Untested, red=Not implemented, grey=Deferred/Disabled/N/A). Never update one
  without the other.
- Verify kernel git tree status is clean (`audio_bringup`, 31 commits) and docs
  don't claim uncommitted changes. Run `arch-navi/tools/check-kernel.sh`,
  `arch-navi/tools/check-navi-config.sh`, `arch-navi/tools/check-docs.sh`, and
  `arch-navi/tools/preflight-arch.sh` before calling docs/artifacts current.
  Canonical docs live under `docs/` (root `README.md`/policy files stay at repo root); run `arch-navi/tools/check-docs.sh` and `arch-navi/tools/check-public-repo.sh`.
- Check `wc -l docs/*.md README.md`; active docs should be significantly shorter than the
  archived versions unless genuinely new reference data was added.
- Run a final stale-term grep over active docs.
- If docs refer to current behavior that changed since the last hardware test,
  state the test evidence/log path or mark it pending; do not imply untested
  behavior is validated.
- Do not change kernel/images/device during a docs-only audit unless asked.

## 7. Report

Summarize:
- docs rewritten/trimmed and line-count reduction
- archive location for old docs
- contradictions/stale claims fixed
- any facts that could not be verified or remain pending
- confirm no code/image/device changes (if docs-only).
