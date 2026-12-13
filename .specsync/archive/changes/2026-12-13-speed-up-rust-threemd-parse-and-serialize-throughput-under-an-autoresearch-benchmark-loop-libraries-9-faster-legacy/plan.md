---
change: speed-up-rust-threemd-parse-and-serialize-throughput-under-an-autoresearch-benchmark-loop-libraries-9-faster-legacy
artifact: plan
---

# Plan

## Approach

Build a Rust benchmark harness (`scripts/bench/rust-bench/`) that links the
local `threemd` crate by path and times the four perf-gate operations
(legacy parse, kind-2 decode, text encode, kind-2 encode) over the pinned
generator inputs and the `Examples/` corpus. Drive an autoresearch loop
(`experiment_set` with Pareto objectives: parse MB/s and encode MB/s, higher
is better) where each experiment profiles-free targets one hot path in
`rust/src/`, keeps only measured wins, and reverts everything else.

## Out of scope

- Swift, TypeScript, and GDScript libraries.
- The CI performance gate workflow itself (perf-gate section 8); this change
  only produces the local harness and library optimizations.
- Format changes, API changes, dependency additions to the published crate,
  merges, tags, releases, or registry publications.
- `apps/sculpt` and `web/`.

## Steps

1. Generate the pinned benchmark inputs with the committed Node generators
   into the gitignored `bench/` directory.
2. Add `scripts/bench/rust-bench/` harness; emit `METRIC` lines (MB/s per
   operation, aggregated).
3. Run an A/A to measure jitter; configure Pareto objectives with an
   evidence-based `min_delta_percent`.
4. Loop: profile-guided single-subsystem optimizations in `rust/src/`
   (lexer, plane splitting, storage decode, serializer buffers), each kept
   only on measured improvement with `cargo test` green.
5. Record results in `.auto/prompt.md` "What's Been Tried" and this change.

## Risks

- Micro-optimizations could overfit to the pinned inputs. Mitigation: the
  inputs are the committed perf-gate generators (real workloads), and every
  change must be a principled improvement (fewer allocations, cheaper
  scanning) that helps all inputs.
- Benchmark noise on a shared GPU Mac. Mitigation: medians, interleaved
  sampling, conservative `min_delta_percent`.
- A "win" could weaken validation. Mitigation: full conformance and
  interchange suites must pass byte-identical; review keeps only safe changes.

## Constraints consulted

- `docs/design/threemd-2.1/perf-gate.md` operations, inputs and method.
- Repository AGENTS.md: SpecSync 6 lifecycle, trust toolchain, no registry
  publication without Leif.
- `LIBRARIES-9` human intent.
