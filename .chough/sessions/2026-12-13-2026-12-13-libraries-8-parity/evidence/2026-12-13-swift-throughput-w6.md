---
kind: evidence
id: 2026-12-13-swift-throughput-w6
aliases: []
claim: "Swift W6 (3205ceb): hoisted per-plane reserved-key Set and pre-sized collapse: legacy_parse +18.1% (114.1->134.7), text_encode +7.8% (53.3->57.5), kind2 controls neutral, 322/322. Swift cumulative: parse 51.4->134.7 (+162%), encode 23.2->57.5 (+148%)."
result: passed
evidence_kind: product-test
revision: 3205ceb557f30462be9a04cb2b6b0e68413a8444
content: 640949fe189799100f71c59820f79b9d11636eabbcbc0e404d8e7ab0cb820fcd
environment: macOS arm64 release builds, scripts/bench/swift, same-window balanced A/B 4 alternating pairs
criteria: [LIBRARIES-12]
requirements: [REQ-ThreeMD-050]
contracts: []
limitations: []
observed: 2026-12-13T22:10:32Z
actor:
  - terminal: t1vm
---
**Swift W6 (3205ceb): hoisted per-plane reserved-key Set and pre-sized collapse: legacy_parse +18.1% (114.1->134.7), text_encode +7.8% (53.3->57.5), kind2 controls neutral, 322/322. Swift cumulative: parse 51.4->134.7 (+162%), encode 23.2->57.5 (+148%).**

Recorded as passed in macOS arm64 release builds, scripts/bench/swift, same-window balanced A/B 4 alternating pairs at revision 3205ceb557f3, observed 2026-12-13T22:10:32Z.
