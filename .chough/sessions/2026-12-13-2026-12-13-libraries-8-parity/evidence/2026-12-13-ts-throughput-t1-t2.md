---
kind: evidence
id: 2026-12-13-ts-throughput-t1-t2
aliases: []
claim: "TS keeps T1-T2 (a9cb70f + T2 commit): native utf8Length fast path (+9.5% text_encode, 5.6x sigma), trim fast path + fence hoist (+2.2% text_encode, marginal). legacy_parse 147->162, text_encode 54.6->65.6 cumulative. bun test 431/431 at each keep."
result: passed
evidence_kind: product-test
revision: 4435ec0376d7091a4d5c27ba6f1d7202323d33c8
content: 7486fe6bc3e7434c996b69b440f46e5ab0e9f5f515ae144c4bd3c14f4fcbdce0
environment: macOS arm64, Bun runtime, scripts/bench/ts on perf-gate inputs, same-window balanced A/B 8 and 4 alternating pairs
criteria: [LIBRARIES-12]
requirements: [REQ-ThreeMD-050]
contracts: []
limitations: []
observed: 2026-12-13T21:56:35Z
actor:
  - terminal: t1vm
---
**TS keeps T1-T2 (a9cb70f + T2 commit): native utf8Length fast path (+9.5% text_encode, 5.6x sigma), trim fast path + fence hoist (+2.2% text_encode, marginal). legacy_parse 147->162, text_encode 54.6->65.6 cumulative. bun test 431/431 at each keep.**

Recorded as passed in macOS arm64, Bun runtime, scripts/bench/ts on perf-gate inputs, same-window balanced A/B 8 and 4 alternating pairs at revision 4435ec0376d7, observed 2026-12-13T21:56:35Z.
