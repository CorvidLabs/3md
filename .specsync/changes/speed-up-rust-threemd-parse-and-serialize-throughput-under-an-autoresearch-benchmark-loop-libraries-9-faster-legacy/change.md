---
id: speed-up-rust-threemd-parse-and-serialize-throughput-under-an-autoresearch-benchmark-loop-libraries-9-faster-legacy
state: implementing
type: feature
base_commit: 77e70957474d38803cee688a7031e3515e4a44de
---

# Speed up Rust threemd parse and serialize throughput under an autoresearch benchmark loop (LIBRARIES-9): faster legacy parse, kind-2 decode, text and kind-2 encode with byte-identical conformance

## Intent

Speed up Rust threemd parse and serialize throughput under an autoresearch benchmark loop (LIBRARIES-9): faster legacy parse, kind-2 decode, text and kind-2 encode with byte-identical conformance

## Affected Canonical Specs

- `ThreeMD`

## Acceptance Criteria

- A local Rust benchmark harness measures legacy parse, kind-2 decode, text encode and kind-2 encode throughput over the performance-gate inputs (synthetic-2000, sculpt-4096, Examples corpus). Kept runs show sustained throughput improvement over the recorded baseline, and the full Rust conformance and interchange test suites pass unchanged, proving conformance output stays byte-identical.

## No-spec Rationale

Not applicable
