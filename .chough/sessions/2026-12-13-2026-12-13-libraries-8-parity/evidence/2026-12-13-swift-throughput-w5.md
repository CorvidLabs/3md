---
kind: evidence
id: 2026-12-13-swift-throughput-w5
aliases: []
claim: "Swift W5 (d8827e6): index-cursor UTF-16 line scan removes per-line String.Index conversions: legacy_parse +22.7% (92.7->113.7), text_encode +13.9% (46.8->53.3), kind2 controls neutral, 322/322 tests. Swift cumulative: parse 51.4->113.7 (+121%), encode 23.2->53.3 (+130%)."
result: passed
evidence_kind: product-test
revision: d8827e6d4383553a20ce697e4dde8e2043ff5f32
content: 712b303cd8aa988a7655ecfaa43d87484bd707fca9a9067fac31e98be6cbb13d
environment: macOS arm64 release builds, scripts/bench/swift, same-window balanced A/B 4 alternating pairs
criteria: [LIBRARIES-12]
requirements: [REQ-ThreeMD-050]
contracts: []
limitations: []
observed: 2026-12-13T22:06:08Z
actor:
  - terminal: t1vm
---
**Swift W5 (d8827e6): index-cursor UTF-16 line scan removes per-line String.Index conversions: legacy_parse +22.7% (92.7->113.7), text_encode +13.9% (46.8->53.3), kind2 controls neutral, 322/322 tests. Swift cumulative: parse 51.4->113.7 (+121%), encode 23.2->53.3 (+130%).**

Recorded as passed in macOS arm64 release builds, scripts/bench/swift, same-window balanced A/B 4 alternating pairs at revision d8827e6d4383, observed 2026-12-13T22:06:08Z.
