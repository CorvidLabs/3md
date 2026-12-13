---
kind: evidence
id: 2026-12-13-swift-throughput-w1-w2-w3
aliases: []
claim: "Swift parity keeps W1-W3 (25d4833, df22bd9, 397fd15): CRLF-skip + allocation-free preflight (+11.3%/+13.7%), borrowed line slices (+6.9%/+2.3%), UTF-16 line splitter (+54.1%/+43.1%) on legacy_parse/text_encode; kind2 controls neutral; swift test 322/322 at each keep. Cumulative legacy_parse 51.4->93.2 MiB/s (+81%), text_encode 23.2->38.3 (+65%)."
result: passed
evidence_kind: product-test
revision: 25a364989eba2934c1308bb029bea0a2402ee022
content: e11c11700f2cc16542f51abd7d828738aafdec85b6b881c7879d69ac9bd42f7d
environment: macOS arm64 release builds, scripts/bench/swift on perf-gate inputs, same-window balanced A/B 4 alternating pairs per win
criteria: [LIBRARIES-12]
requirements: [REQ-ThreeMD-050]
contracts: []
limitations: []
observed: 2026-12-13T21:40:16Z
actor:
  - terminal: t1vm
---
**Swift parity keeps W1-W3 (25d4833, df22bd9, 397fd15): CRLF-skip + allocation-free preflight (+11.3%/+13.7%), borrowed line slices (+6.9%/+2.3%), UTF-16 line splitter (+54.1%/+43.1%) on legacy_parse/text_encode; kind2 controls neutral; swift test 322/322 at each keep. Cumulative legacy_parse 51.4->93.2 MiB/s (+81%), text_encode 23.2->38.3 (+65%).**

Recorded as passed in macOS arm64 release builds, scripts/bench/swift on perf-gate inputs, same-window balanced A/B 4 alternating pairs per win at revision 25a364989eba, observed 2026-12-13T21:40:16Z.
