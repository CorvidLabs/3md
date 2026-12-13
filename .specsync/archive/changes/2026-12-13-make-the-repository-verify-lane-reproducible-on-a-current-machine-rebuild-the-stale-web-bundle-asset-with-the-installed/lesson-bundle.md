# Lesson bundle: make-the-repository-verify-lane-reproducible-on-a-current-machine-rebuild-the-stale-web-bundle-asset-with-the-installed

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Make the repository verify lane reproducible on a current machine: rebuild the stale web bundle asset with the installed Bun (Leif approved committing this bundle artifact) and correct the js Unicode-skew test's runtime-conditional premise so it asserts the library's pinned unicode-normalization behavior instead of branching on the runtime's Unicode version
- **Kind**: BugFix
- **Paths**: js/test/structured.test.ts, web/assets/three-md.js
- **Acceptance**: On a machine with the installed Bun 1.3.14, the full verify lane (lint, build, Swift tests, js, rust, interchange, element-bundle, editor) completes green: the js suite passes with the Unicode-skew test asserting the pinned dependency's behavior, and the element-bundle drift check passes against the refreshed committed asset. No conformance fixture, library behavior, or API changes.

## Evidence

- Verification commit: `6a434a235f61e80dc305a4f9c0a94afa1c4e290c`
- Base commit: `6e8f04b4641c5c13be60d7653a89cb4722076df9`
- Verified by: `specsync check (no spec in scope)`

## From the change's context.md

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

## From the change's testing.md

# Testing

- `bun scripts/check-element-bundle.mjs` (the element-bundle lane task) passes
  against the refreshed committed asset.
- The js suite (`bun test` in js/) passes, including the corrected Unicode-skew
  test, on the installed Bun 1.3.14 (Unicode 15.1) — the assertions no longer
  depend on the runtime version.
- The full verify lane (`fledge lanes run verify`) completes all eight steps
  green: lint, build, Swift tests, js, rust, interchange, element-bundle,
  editor.
- No conformance fixture, interchange vector, or library test is modified.

## Where these lessons go

This change declared no affected specs, so there is no module context to fold into.
