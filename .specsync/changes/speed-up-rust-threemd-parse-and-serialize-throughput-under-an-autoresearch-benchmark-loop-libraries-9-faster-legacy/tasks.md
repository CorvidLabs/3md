---
change: speed-up-rust-threemd-parse-and-serialize-throughput-under-an-autoresearch-benchmark-loop-libraries-9-faster-legacy
artifact: tasks
---

# Tasks

- T1. Generate pinned inputs: `node scripts/bench/generate-synthetic.mjs
  --out bench/` and `generate-sculpt.mjs --out bench/` (after building the
  JS library they read).
- T2. Add the Rust benchmark harness under `scripts/bench/rust-bench/`
  emitting `METRIC` lines; wire `.auto/measure.sh` and `.auto/checks.sh`.
- T3. Measure A/A jitter; set autoresearch Pareto objectives.
- T4. Run the optimization loop over `rust/src/`; each kept run is one
  principled speedup with the full Rust test suite green.
- T5. Summarize kept optimizations, updated this artifact set and the
  session report; leave merge/release to Leif.
