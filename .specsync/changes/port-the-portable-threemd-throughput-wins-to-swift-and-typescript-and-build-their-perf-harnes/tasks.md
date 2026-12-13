---
change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
artifact: tasks
---

# Tasks

- [x] PT-T1. Build the Swift perf harness on the perf-gate operations (scripts/bench/swift) and record the baseline: legacy_parse 51.4, kind2_decode 687.3, text_encode 23.2, kind2_encode 1250.6 MiB/s.
- [x] PT-T2. Profile Swift (sampling); identify port candidates in evidence order. Three candidates confirmed and shipped as W1-W3 (CRLF/preflight alloc, borrowed line slices, UTF-16 line splitter): legacy_parse 51.4->93.2 (+81%), text_encode 23.2->38.3 (+65%), each A/B-evidenced, 322/322 tests.
- [x] PT-T3. Build the TypeScript harness (scripts/bench/ts) and record its baseline (bun, 7 samples): legacy_parse 150.5, kind2_decode 494.0, text_encode 53.4, kind2_encode 348.2 MiB/s.
- [ ] PT-T4. Port the validated Swift wins; same-window A/B each; full swift test.
- [ ] PT-T5. Port the portable TypeScript wins; same-window A/B each; full js test.
- [ ] PT-T6. Final: all language suites, interchange fixtures, perf numbers recorded in the change.
