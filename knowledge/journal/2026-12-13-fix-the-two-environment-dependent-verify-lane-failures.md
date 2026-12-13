---
id: 2026-12-13-fix-the-two-environment-dependent-verify-lane-failures
title: Fix the two environment-dependent verify-lane failures documented in…
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-13
time: 2026-12-13T17:45:52Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-13-env-lane-gate-fixes.md
  - .specsync/archive/changes/2026-12-13-make-the-repository-verify-lane-reproducible-on-a-current-machine-rebuild-the-stale-web-bundle-asset-with-the-installed/
record: .chough/archive/sessions/2026-12-13-env-lane-gate-fixes.md
actor:
  - terminal: t1vm
---
# Fix the two environment-dependent verify-lane failures documented in…

Fix the two environment-dependent verify-lane failures documented in PR #102: rebuild the stale web bundle asset with the current Bun (Leif approved committing the bundle artifact for this fix) and correct the js Unicode-skew test's runtime-conditional premise to assert the library's pinned-dependency behavior. Direct instruction: Leif, pi chat, 2026-12-13, typed yes to 'both, separate PR'.

Read more: [the story](../../.chough/archive/sessions/2026-12-13-env-lane-gate-fixes.md) · [the archived change](../../.specsync/archive/changes/2026-12-13-make-the-repository-verify-lane-reproducible-on-a-current-machine-rebuild-the-stale-web-bundle-asset-with-the-installed/)
