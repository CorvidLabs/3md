---
change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
artifact: tasks
---

# Tasks

- [x] PT-T1. Build the Swift perf harness on the perf-gate operations (scripts/bench/swift) and record the baseline: legacy_parse 51.4, kind2_decode 687.3, text_encode 23.2, kind2_encode 1250.6 MiB/s.
- [x] PT-T2. Profile Swift (sampling); identify port candidates in evidence order. Three candidates confirmed and shipped as W1-W3 (CRLF/preflight alloc, borrowed line slices, UTF-16 line splitter): legacy_parse 51.4->93.2 (+81%), text_encode 23.2->38.3 (+65%), each A/B-evidenced, 322/322 tests.
- [x] PT-T3. Build the TypeScript harness (scripts/bench/ts) and record its baseline (bun, 7 samples): legacy_parse 150.5, kind2_decode 494.0, text_encode 53.4, kind2_encode 348.2 MiB/s.
- [x] PT-T4. Port the validated Swift wins; same-window A/B each; full swift test. Six keeps W1-W6 (25d4833, df22bd9, 397fd15, ce37ec2, d8827e6, 3205ceb), each A/B-evidenced in same-window balanced pairs; swift test 322/322 at every keep. legacy_parse 51.4->134.7 (+162%), text_encode 23.2->57.5 (+148%).
- [x] PT-T5. Port the portable TypeScript wins; same-window A/B each; full js test. Two keeps T1-T2 (a9cb70f, 3c9a575): native utf8Length fast path (+9.5% text_encode) and trim/fence fast paths. legacy_parse 147->162, text_encode 54.6->65.6; bun test 431/431 at every keep.
- [x] PT-T6. Final: all language suites, interchange fixtures, perf numbers recorded in the change. swift test 322/322, bun test 431/431, cargo test 9/9 suites green; no conformance or interchange fixture touched (the change touches only Sources/ThreeMD, js/src, scripts/bench). Numbers above; evidence entries under LIBRARIES-12 in the chough session.
