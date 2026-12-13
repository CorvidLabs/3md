---
change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
artifact: testing
---

# Testing

## Requirement evidence

| Requirement | Canonical requirement | Planned tests | Evidence |
|---|---|---|---|
| REQ-ThreeMD-050 | Throughput parity, behavior unchanged (change-local PT-01) | swift test, bun test, cargo test, interchange fixtures, harness A/B | Delivered: Swift W1-W6 (parse +162%, encode +148%), TS T1-T2 (parse +10%, encode +20%); swift test 322/322, bun test 431/431, cargo test 9/9; every keep A/B-evidenced in same-window balanced pairs; no fixture or interchange change. Chough evidence entries 2026-12-13-swift-throughput-w1-w2-w3, -w5, -w6 and -ts-t1-t2 under LIBRARIES-12. |
