---
change: make-the-repository-verify-lane-reproducible-on-a-current-machine-rebuild-the-stale-web-bundle-asset-with-the-installed
artifact: context
---

# Context

The Rust throughput PR (#102, branch perf/rust-throughput-libraries-9) ran the
repository verify lane and two steps failed for environment reasons, both
documented in the PR body:

1. `js`: structured.test.ts "Unicode skew vectors outside Unicode 13.0" gates its
   expectations on `process.versions.unicode`. The installed Bun 1.3.14 reports
   Unicode 15.1, but the NFC behavior under test comes from the pinned
   `unicode-normalization` dependency, whose data is Unicode 16. The runtime
   conditional therefore picks the wrong branch on this machine and the test
   fails deterministically. `js/` is byte-identical to main.
2. `element-bundle`: the drift check reports `web/assets/three-md.js` stale —
   the committed asset was built with a different Bun version than 1.3.14.
   `js/`, `web/`, `element/` are byte-identical to main.

Leif directly instructed the fix (pi chat, 2026-12-13): "Yes — both, separate
PR", adopting the proposal to rebuild the bundle with the current Bun and
commit it (an explicit override of the standing do-not-commit-bundle note for
this artifact), and to correct the test's premise to assert the library's
pinned-dependency behavior. Both failures reproduce identically on unmodified
main in this environment; neither is a regression from any PR code.

Constraints: no conformance fixture, library behavior, or API change. The test
fix must assert behavior that is deterministic on every machine (the pinned
dependency), not a new conditional. The rebuilt bundle must pass the existing
drift gate unchanged.
