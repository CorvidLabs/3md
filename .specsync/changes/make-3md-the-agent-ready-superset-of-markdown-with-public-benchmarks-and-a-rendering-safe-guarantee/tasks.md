---
change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
artifact: tasks
---

# Tasks

- [x] T1: Spec delta — add REQ-ThreeMD-047 and REQ-ThreeMD-048 to
  specs/ThreeMD/ThreeMD.spec.md; write deltas/ThreeMD.md; `specsync check` green.
- [x] T2: Rendering-safety evidence under docs/evidence/agent-speed-3md/ with the
  renderer named and the actual rendered output of a committed 3md document.
- [x] T3: Multi-plane corpus generator (>= 10,000 lines, thousands of planes,
  deterministic, SHA-256 asserted) + the pinned smaller comparison inputs.
- [x] T4: scripts/bench/public/ harness with one entry command; per-language
  measurement programs emitting METRIC lines including plane-selection latency.
- [x] T5: Evidence run committed with hardware/toolchain/pin metadata; run twice
  to document the jitter band.
- [x] T6: README agent-access pitch section quoting only committed evidence.
- [ ] T7: Verify lane green; `chough change check --commit`; review gate for Leif.
