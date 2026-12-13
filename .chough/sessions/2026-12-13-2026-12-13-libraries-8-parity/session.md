---
kind: session
id: 2026-12-13-2026-12-13-libraries-8-parity
aliases: [2026-12-13-libraries-8-parity]
objective: "Leif approved (pi chat 2026-12-13, 'yes' to 'Want me to scope it as a LIBRARIES-8 change and start with profiling the Swift parser?'): LIBRARIES-8 parity — port the Rust throughput loop's portable wins to Swift and TypeScript. Start: profile the Swift parser, then scope the SpecSync change with evidence."
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
pr: ""
criteria: [LIBRARIES-12]
requirements: []
cases: []
design: []
files: []
observations:
  - 2026-12-13-swift-throughput-w1-w2-w3
  - 2026-12-13-ts-throughput-t1-t2
  - 2026-12-13-swift-throughput-w5
  - 2026-12-13-swift-throughput-w6
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
---
# Leif approved (pi chat 2026-12-13, 'yes' to 'Want me to scope it as a LIBRARIES-8 change and start with profiling the Swift parser?'): LIBRARIES-8 parity — port the Rust throughput loop's portable wins to Swift and TypeScript. Start: profile the Swift parser, then scope the SpecSync change with evidence.

## Goal

Leif approved (pi chat 2026-12-13, 'yes' to 'Want me to scope it as a LIBRARIES-8 change and start with profiling the Swift parser?'): LIBRARIES-8 parity — port the Rust throughput loop's portable wins to Swift and TypeScript. Start: profile the Swift parser, then scope the SpecSync change with evidence.

## Where it stands

## Decisions and why

- 0xLeif decided "Scope approval: LIBRARIES-8 Swift/TypeScript throughput parity": "yes" (pi chat, 2026-12-13 MST, answering 'Want me to scope it as a LIBRARIES-8 change and start with profiling the Swift parser?'); recorded by Qwen4-35B-A3B-oQ6e-mtp via pi; a relayed claim, not authenticated; ran specsync change approve port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes as 0xLeif

## What was verified

- [Swift parity keeps W1-W3 (25d4833, df22bd9, 397fd15): CRLF-skip + allocation-free preflight (+11.3%/+13.7%), borrowed line slices (+6.9%/+2.3%), UTF-16 line splitter (+54.1%/+43.1%) on legacy_parse/text_encode; kind2 controls neutral; swift test 322/322 at each keep. Cumulative legacy_parse 51.4->93.2 MiB/s (+81%), text_encode 23.2->38.3 (+65%).](evidence/2026-12-13-swift-throughput-w1-w2-w3.md)
- [TS keeps T1-T2 (a9cb70f + T2 commit): native utf8Length fast path (+9.5% text_encode, 5.6x sigma), trim fast path + fence hoist (+2.2% text_encode, marginal). legacy_parse 147->162, text_encode 54.6->65.6 cumulative. bun test 431/431 at each keep.](evidence/2026-12-13-ts-throughput-t1-t2.md)
- [Swift W5 (d8827e6): index-cursor UTF-16 line scan removes per-line String.Index conversions: legacy_parse +22.7% (92.7->113.7), text_encode +13.9% (46.8->53.3), kind2 controls neutral, 322/322 tests. Swift cumulative: parse 51.4->113.7 (+121%), encode 23.2->53.3 (+130%).](evidence/2026-12-13-swift-throughput-w5.md)
- [Swift W6 (3205ceb): hoisted per-plane reserved-key Set and pre-sized collapse: legacy_parse +18.1% (114.1->134.7), text_encode +7.8% (53.3->57.5), kind2 controls neutral, 322/322. Swift cumulative: parse 51.4->134.7 (+162%), encode 23.2->57.5 (+148%).](evidence/2026-12-13-swift-throughput-w6.md)

## Open threads

## Timeline

- 2026-12-13T21:06:44Z · start · intent → intent · Leif approved (pi chat 2026-12-13, 'yes' to 'Want me to scope it as a LIBRARIES-8 change and start with profiling the Swift parser?'): LIBRARIES-8 parity — port the Rust throughput loop's portable wins to Swift and TypeScript. Start: profile the Swift parser, then scope the SpecSync change with evidence. ^t-38d01c
  - revision: 40afa6265b77e36098ff98718d9ac0749b6ad397
  - by: unknown agent (hc t1vm)
- 2026-12-13T21:11:28Z · gate-opened · intent → intent · Scope approval: LIBRARIES-8 Swift/TypeScript throughput parity ^t-824cf6
  - native_change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
  - revision: 40afa6265b77e36098ff98718d9ac0749b6ad397
  - holds: intent
  - drives: approve
  - by: unknown agent (hc t1vm)
- 2026-12-13T21:11:37Z · gate-closed · intent → intent · Scope approval: LIBRARIES-8 Swift/TypeScript throughput parity ^t-391ee5
  - native_change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
  - revision: 40afa6265b77e36098ff98718d9ac0749b6ad397
  - relayed_by:
    - decided_by: 0xLeif
    - words: yes
    - where: pi chat, 2026-12-13 MST, answering 'Want me to scope it as a LIBRARIES-8 change and start with profiling the Swift parser?'
    - recorded_by: Qwen4-35B-A3B-oQ6e-mtp via pi
    - summary_digest: d7417e6ef5062858be1093006b542598217e4b0d6b0afbe7cc28bd19c7d14b76
    - list: 5e5f3842225d
    - native: specsync change approve port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
    - actor: 0xLeif
  - by: unknown agent (hc t1vm)
- 2026-12-13T21:11:38Z · advance · intent → design ·  ^t-732014
  - native_change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
  - revision: 40afa6265b77e36098ff98718d9ac0749b6ad397
  - by: unknown agent (hc t1vm)
- 2026-12-13T21:11:38Z · advance · design → plan ·  ^t-f40e8f
  - native_change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
  - revision: 40afa6265b77e36098ff98718d9ac0749b6ad397
  - by: unknown agent (hc t1vm)
- 2026-12-13T21:11:38Z · advance · plan → build · native:approved ^t-eb8a4b
  - native_change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
  - gate: native:approved
  - revision: 40afa6265b77e36098ff98718d9ac0749b6ad397
  - by: unknown agent (hc t1vm)
- 2026-12-13T21:11:38Z · advance · build → test · native:approved ^t-aa8505
  - native_change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
  - gate: native:approved
  - revision: 40afa6265b77e36098ff98718d9ac0749b6ad397
  - by: unknown agent (hc t1vm)
- 2026-12-13T21:11:38Z · advance · test → accept · native:approved ^t-cb973a
  - native_change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
  - gate: native:approved
  - revision: 40afa6265b77e36098ff98718d9ac0749b6ad397
  - by: unknown agent (hc t1vm)
- 2026-12-13T22:17:01Z · direct-native-write · accept → accept · port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes's lifecycle records changed outside Chough: state.json changed, review.json added, review-attempts.json added, verification.json added, verification-attempts.json added; state approved → verifying ^t-30e173
  - native_change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
  - revision: e4ff1e8f6f0b7f6da1fe97e4410354e78883e64f
  - direct_write:
    - change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
    - files:
      - state.json: changed
      - review.json: added
      - review-attempts.json: added
      - verification.json: added
      - verification-attempts.json: added
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t1vm)
- 2026-12-13T22:17:01Z · advance · accept → done · native:archived ^t-df2d49
  - native_change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
  - gate: native:archived
  - revision: e4ff1e8f6f0b7f6da1fe97e4410354e78883e64f
  - by: unknown agent (hc t1vm)
