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
