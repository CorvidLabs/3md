---
change: speed-up-rust-threemd-parse-and-serialize-throughput-under-an-autoresearch-benchmark-loop-libraries-9-faster-legacy
artifact: requirements
---

# Requirements

- R1. A reproducible benchmark harness under `scripts/bench/` measures, for
  the Rust `threemd` crate: legacy text parse, kind-2 decode, text encode,
  and kind-2 encode. Inputs are the perf-gate generators' outputs plus the
  `Examples/` corpus, per `docs/design/threemd-2.1/perf-gate.md`.
- R2. The harness emits `METRIC` lines suitable for the autoresearch loop and
  is stable enough (median of samples) that small gains are distinguishable
  from noise.
- R3. Optimizations to `rust/src/` land only when the benchmark improves and
  the full `cargo test` suite in `rust/` passes with byte-identical
  conformance and interchange results.
- R4. Public API signatures, the frozen text grammar, and format behavior are
  unchanged. The optimizer does not weaken validation.
- R5. Work is recorded through the autoresearch session (`.auto/`, Pi session
  tree) and this SpecSync change; no direct merges, releases or registry
  publications.
