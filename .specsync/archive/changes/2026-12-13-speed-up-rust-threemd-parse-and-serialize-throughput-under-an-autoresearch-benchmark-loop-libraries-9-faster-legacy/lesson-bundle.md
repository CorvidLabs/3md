# Lesson bundle: speed-up-rust-threemd-parse-and-serialize-throughput-under-an-autoresearch-benchmark-loop-libraries-9-faster-legacy

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Speed up Rust threemd parse and serialize throughput under an autoresearch benchmark loop (LIBRARIES-9): faster legacy parse, kind-2 decode, text and kind-2 encode with byte-identical conformance
- **Kind**: Feature
- **Specs**: ThreeMD
- **Paths**: scripts/bench/
- **Acceptance**: A local Rust benchmark harness measures legacy parse, kind-2 decode, text encode and kind-2 encode throughput over the performance-gate inputs (synthetic-2000, sculpt-4096, Examples corpus). Kept runs show sustained throughput improvement over the recorded baseline, and the full Rust conformance and interchange test suites pass unchanged, proving conformance output stays byte-identical.

## Evidence

- Verification commit: `c2a5120a86339e4a2e5469df276be563c7703e24`
- Base commit: `77e70957474d38803cee688a7031e3515e4a44de`
- Verified by: `specsync check --spec ThreeMD`

## From the change's context.md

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

## From the change's testing.md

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

## Where these lessons go

- `specs/ThreeMD/context.md`
