---
id: guard-lzfse-plane-index-test-assertions-for-linux-ci
state: verifying
type: bug_fix
base_commit: 9fbd490caa273f1671cd9b54c5d2e44675a008ba
---

# Guard lzfse plane-index test assertions for Linux CI

## Intent

Guard lzfse plane-index test assertions for Linux CI

## Affected Canonical Specs

- `ThreeMD`

## Acceptance Criteria

- DocumentStoragePlaneIndexTests passes on both macOS and Linux CI

## No-spec Rationale

Wrap lzfse compression test assertions in #if canImport(Compression) so Linux CI passes; no spec text change.
