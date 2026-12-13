---
change: make-the-repository-verify-lane-reproducible-on-a-current-machine-rebuild-the-stale-web-bundle-asset-with-the-installed
artifact: testing
---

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
