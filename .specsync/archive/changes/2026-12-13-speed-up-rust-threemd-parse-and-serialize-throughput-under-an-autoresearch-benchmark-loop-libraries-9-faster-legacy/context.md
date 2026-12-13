---
change: speed-up-rust-threemd-parse-and-serialize-throughput-under-an-autoresearch-benchmark-loop-libraries-9-faster-legacy
artifact: context
---

# Context

Leif asked (pi chat, 2026-12-12) for an autoresearch session on 3md
parse/serialize throughput. He chose "Parse/serialize throughput" from the
offered objectives. This change covers the Rust library, which is the fastest
to iterate on locally and the one the repo's performance-gate design already
names for `legacy_parse`, `kind2_decode`, `text_encode` and `kind2_encode`.

The repository already defines the measurement design in
`docs/design/threemd-2.1/perf-gate.md` (operations, inputs, method) and the
committed input generators `scripts/bench/generate-synthetic.mjs` and
`scripts/bench/generate-sculpt.mjs` with pinned SHA-256. No local harness
exists yet; this change adds one under `scripts/bench/` and optimizes
`rust/src/` against it.

Constraints a mid-flight session needs:

- Public API, frozen 1.0 text grammar, and all conformance/interchange
  fixtures stay byte-identical. Only speed changes.
- The benchmark inputs come from the committed generators; no new
  benchmark-specific inputs and no overfitting to them.
- Every kept run must pass `cargo test` in `rust/` unchanged.
- The human intent is `LIBRARIES-9` in `hi/libraries.md`.
