---
change: speed-up-rust-threemd-parse-and-serialize-throughput-under-an-autoresearch-benchmark-loop-libraries-9-faster-legacy
artifact: testing
---

# Testing

- Correctness gate for every experiment: `cargo test` in `rust/` passes with
  the existing conformance, interchange, structured, editing, extensions and
  file-composition suites unchanged. Fixtures stay byte-identical.
- The benchmark harness itself is verified by determinism: repeated A/A runs
  show stable medians; generated inputs are checked against their pinned
  SHA-256 by the committed generators.
- Each kept optimization is additionally sanity-checked by decoding one
  `Examples/*.3md` file before and after and comparing the serialized
  canonical text byte-for-byte (covered by the existing suite, restated here
  as the acceptance shape for R3).

## Requirement evidence

| Requirement | Canonical requirement | Planned tests | Evidence |
|---|---|---|---|
| Rust parse/serialize throughput | REQ-ThreeMD-046 | The committed harness (scripts/bench/rust-bench) over pinned SHA-256 inputs; the full Rust suite (conformance, interchange, structured, editing, extensions, file-composition) on every kept optimization | Done — merged as PR #102: 37 experiment runs (17 kept), parse 37.1 -> 101.0 MiB/s (~2.5x), encode 22.1 -> 94.2 (~3.4x), parity 100%, zero behavior deltas (`cargo test` green on every keep); `fledge trust verify` exit 0 on the merge tree |
