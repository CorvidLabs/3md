# Lesson bundle: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
- **Kind**: Feature
- **Specs**: ThreeMD
- **Paths**: yes — Sources/ThreeMD, js/src, scripts/bench/swift, scripts/bench/ts
- **Acceptance**: The Swift and TypeScript harnesses report on the committed perf-gate inputs: Swift text_encode above 100 MiB/s and legacy_parse above 150 MiB/s; TypeScript improved on its baseline for legacy_parse and text_encode; all three language test suites pass; no conformance, interchange, or format fixture changes; behavior byte-identical

## Evidence

- Verification commit: `163af091e4272e0ba7894a632a5a9a3e009a5519`
- Base commit: `40afa6265b77e36098ff98718d9ac0749b6ad397`
- Verified by: `specsync check --spec ThreeMD`

## From the change's context.md

# Context

The 2.2.2 Rust throughput loop (LIBRARIES-9, PRs #102 and #106) took Rust from
37.1 to 116.5 MiB/s parse and 22.1 to 104.8 MiB/s encode on the committed
perf-gate inputs. Swift and TypeScript stayed the 2.1.0 library. The 2.2.2
notes say so; this change is the parity follow-up Leif approved on
2026-12-13 ("yes" to starting with profiling the Swift parser).

Measured Swift baseline (scripts/bench/swift, 7 samples, perf-gate inputs):
legacy_parse 51.4, kind2_decode 687.3, text_encode 23.2, kind2_encode
1250.6 MiB/s. The sampling profile shows text_encode dominated by
DocumentStorageValidation.canonicalData re-parsing the whole source for
validation (31% of samples), Parser.parseBody materializing lines with
Collection.split (~8%), and heavy array allocation churn. The kind2 paths are
already respectable; the text paths are where the Rust loop's wins port.

## From the change's testing.md

# Testing

## Requirement evidence

| Requirement | Canonical requirement | Planned tests | Evidence |
|---|---|---|---|
| REQ-ThreeMD-050 | Throughput parity, behavior unchanged (change-local PT-01) | swift test, bun test, cargo test, interchange fixtures, harness A/B | Delivered: Swift W1-W6 (parse +162%, encode +148%), TS T1-T2 (parse +10%, encode +20%); swift test 322/322, bun test 431/431, cargo test 9/9; every keep A/B-evidenced in same-window balanced pairs; no fixture or interchange change. Chough evidence entries 2026-12-13-swift-throughput-w1-w2-w3, -w5, -w6 and -ts-t1-t2 under LIBRARIES-12. |

## Where these lessons go

- `specs/ThreeMD/context.md`
