---
change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
artifact: plan
---

# Plan

## Approach

Build the committed Swift and TypeScript perf harnesses on the perf-gate
operations and inputs, then port the Rust loop's portable wins in evidence-led
order: Swift first (worst baseline), then TypeScript. Each port keeps behavior
byte-identical and is validated by the language's full test suite plus a
same-window A/B on the harness.

## Out of scope

Hardware-specific wins (AArch64 CRC intrinsics, unsafe UTF-8 gating), any
format, API, grammar, fixture, or strictness change, and the CLI or app
surfaces. Rust is done and stays done.

## Steps

1. Commit scripts/bench/swift (done in this branch's first commit) and build
   scripts/bench/ts to the same perf-gate operations table.
2. Record Swift and TypeScript baselines; profile each.
3. Swift: canonical text writer without full re-parse validation where the
   round-trip contract allows it, borrowed or byte-indexed line handling in
   place of Collection.split materialization, and capacity hints.
4. TypeScript: the portable equivalents (writer reuse, single-span collapse,
   capacity hints; no unsafe or SIMD expectations).
5. Same-window balanced A/B per win; keep only what clears the noise floor;
   full test suites in all languages at the end.

## Risks

The re-parse skip is a validation-semantics change on its face; it stays
inside the existing round-trip contract (validated input reproduces
byte-identically) and any candidate that would weaken strictness is dropped.

## Constraints consulted

docs/design/threemd-2.1/perf-gate.md sections 1-2 (operations, inputs,
generators); the Rust loop's frozen-contract list and its closed-doors list in
.auto/ideas.md.
