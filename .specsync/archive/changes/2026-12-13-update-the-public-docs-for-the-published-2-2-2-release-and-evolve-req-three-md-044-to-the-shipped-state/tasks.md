---
change: update-the-public-docs-for-the-published-2-2-2-release-and-evolve-req-three-md-044-to-the-shipped-state
artifact: tasks
---

# Tasks

- [x] DC-T1. Update README.md, js/README.md, element/README.md, ROADMAP.md, and docs/MIGRATION-2.1.md to the published 2.2.2 state (tag v2.2.2 is 33f04d0, npm and crates.io serve 2.2.2, the Homebrew formula awaits its TAP secret).
- [x] DC-T2. Evolve REQ-ThreeMD-044 in the MODIFIED delta to the published-state prose.
- [x] DC-T3. Regenerate docs.3md and web/docs.3md with `node scripts/build-docs-3md.mjs`.
- [x] DC-T4. `specsync check --strict --force --require-coverage 100` green; ship; open the PR.
- (DC-T1..T4 complete: docs updated, docs.3md regenerated, REQ-ThreeMD-044 delta in place; check/ship/PR is DC-T4 itself.)
