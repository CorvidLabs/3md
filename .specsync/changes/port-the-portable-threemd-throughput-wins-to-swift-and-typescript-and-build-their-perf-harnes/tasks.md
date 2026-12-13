---
change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
artifact: tasks
---

# Tasks

- [x] PT-T1. Build the Swift perf harness on the perf-gate operations (scripts/bench/swift) and record the baseline: legacy_parse 51.4, kind2_decode 687.3, text_encode 23.2, kind2_encode 1250.6 MiB/s.
- [ ] PT-T2. Profile Swift (sampling); identify port candidates in evidence order.
- [ ] PT-T3. Build the TypeScript harness (scripts/bench/ts) and record its baseline.
- [ ] PT-T4. Port the validated Swift wins; same-window A/B each; full swift test.
- [ ] PT-T5. Port the portable TypeScript wins; same-window A/B each; full js test.
- [ ] PT-T6. Final: all language suites, interchange fixtures, perf numbers recorded in the change.
