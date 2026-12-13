# Rust parse and serialize throughput

## MODIFIED

### REQUIREMENT REQ-ThreeMD-046

The Rust library SHALL be measurable and optimizable for parse and serialize throughput under a local, reproducible benchmark harness derived from the committed performance-gate design and generators, without changing the public API, the frozen text grammar, or any conformance or interchange result.

Acceptance Criteria:
- A local harness times legacy parse, kind-2 decode, text encode and kind-2 encode over the pinned generator inputs and the Examples corpus, and emits stable medians.
- Every kept optimization passes the full Rust conformance and interchange test suites with byte-identical results.
- Optimizations are principled code improvements, not input-specific shortcuts, and no validation is weakened.

(Materialized from the approved change `speed-up-rust-threemd-parse-and-serialize-throughput-under-an-autoresearch-benchmark-loop-libraries-9-faster-legacy`, merged as PR #102.)
