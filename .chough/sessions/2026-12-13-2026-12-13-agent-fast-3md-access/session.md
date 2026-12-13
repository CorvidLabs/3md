---
kind: session
id: 2026-12-13-2026-12-13-agent-fast-3md-access
aliases: [2026-12-13-agent-fast-3md-access]
objective: "Leif's vision (typed 2026-12-13, pi chat): 3md as the human+agent file standard; agents must handle 10k-100k-line documents by addressing planes, not reading whole files — export a plane (e.g. index 500, 6000) as JSON or binary for exact, small context. First build per Leif's answers: public speed benchmarks (agent story: whole-doc parse + plane-extraction latency), then JSON surface at parity across Swift/TypeScript/Rust including plane/range addressing. Question: none open; next: roadmap/SpecSync change scoping."
intent_scope: ""
modules: []
stage: done
stage_status: active
iteration: 1
callers: []
native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
pr: ""
criteria: [LIBRARIES-10]
requirements: []
cases: []
design: []
files: []
observations: []
bugs: []
blockers: []
waiting_on_human: []
run_consents: []
next: Continue done
---
# Leif's vision (typed 2026-12-13, pi chat): 3md as the human+agent file standard; agents must handle 10k-100k-line documents by addressing planes, not reading whole files — export a plane (e.g. index 500, 6000) as JSON or binary for exact, small context. First build per Leif's answers: public speed benchmarks (agent story: whole-doc parse + plane-extraction latency), then JSON surface at parity across Swift/TypeScript/Rust including plane/range addressing. Question: none open; next: roadmap/SpecSync change scoping.

## Goal

Leif's vision (typed 2026-12-13, pi chat): 3md as the human+agent file standard; agents must handle 10k-100k-line documents by addressing planes, not reading whole files — export a plane (e.g. index 500, 6000) as JSON or binary for exact, small context. First build per Leif's answers: public speed benchmarks (agent story: whole-doc parse + plane-extraction latency), then JSON surface at parity across Swift/TypeScript/Rust including plane/range addressing. Question: none open; next: roadmap/SpecSync change scoping.

## Where it stands

## Decisions and why

- 0xLeif decided "Scope approval of the change definition make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee: public benchmarks + superset guarantee (REQ-ThreeMD-047/048)": "I approve" (pi chat 01a26b65-77ba-7294-bee8-bbb1fe537106, 2026-12-13T17:01 MST); recorded by Qwen4-35B-A3B-oQ6e-mtp via pi; a relayed claim, not authenticated; ran specsync change approve make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee as 0xLeif

## What was verified

## Open threads

## Timeline

- 2026-12-13T16:33:09Z · start · intent → intent · Leif's vision (typed 2026-12-13, pi chat): 3md as the human+agent file standard; agents must handle 10k-100k-line documents by addressing planes, not reading whole files — export a plane (e.g. index 500, 6000) as JSON or binary for exact, small context. First build per Leif's answers: public speed benchmarks (agent story: whole-doc parse + plane-extraction latency), then JSON surface at parity across Swift/TypeScript/Rust including plane/range addressing. Question: none open; next: roadmap/SpecSync change scoping. ^t-c60488
  - revision: 714f2c969ee9072e7cee8010b8d3648127b3759c
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:00:05Z · gate-opened · intent → intent · Scope approval of the change definition make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee: public benchmarks + superset guarantee (REQ-ThreeMD-047/048) ^t-82a92d
  - revision: 6bc871bcf5e9592b84e4af729c5c0b527a3bc553
  - holds: intent
  - drives: approve
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:04:44Z · gate-closed · intent → intent · Scope approval of the change definition make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee: public benchmarks + superset guarantee (REQ-ThreeMD-047/048) ^t-2e56d3
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - revision: ed98657c381be19f71104629d7f2aa70d6ac3811
  - relayed_by:
    - decided_by: 0xLeif
    - words: I approve
    - where: pi chat 01a26b65-77ba-7294-bee8-bbb1fe537106, 2026-12-13T17:01 MST
    - recorded_by: Qwen4-35B-A3B-oQ6e-mtp via pi
    - summary_digest: 84df64d5947042afe262767d03acd58c2198b3892148f4cc2e72b81b50f86fdf
    - list: c926b74f436e
    - native: specsync change approve make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
    - actor: 0xLeif
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:05:04Z · advance · intent → design ·  ^t-c2dad0
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - revision: ed98657c381be19f71104629d7f2aa70d6ac3811
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:40:42Z · direct-native-write · design → design · make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee's lifecycle records changed outside Chough: verification-attempts.json added; state stays approved ^t-876db9
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - revision: 3cafb4f2946ffa8e603118d51fc1a4a26847b210
  - direct_write:
    - change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
    - files:
      - verification-attempts.json: added
    - before_state: approved
    - after_state: approved
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:40:42Z · direct-native-write · design → design · make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee's lifecycle records changed outside Chough: state.json changed, verification.json added, verification-attempts.json changed; state approved → verifying ^t-1d89c6
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - revision: 3cafb4f2946ffa8e603118d51fc1a4a26847b210
  - direct_write:
    - change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
    - files:
      - state.json: changed
      - verification.json: added
      - verification-attempts.json: changed
    - before_state: approved
    - after_state: verifying
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:40:42Z · advance · design → plan ·  ^t-5e511e
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - revision: 3cafb4f2946ffa8e603118d51fc1a4a26847b210
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:40:42Z · advance · plan → build · native:verifying ^t-fb3f5a
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - gate: native:verifying
  - revision: 3cafb4f2946ffa8e603118d51fc1a4a26847b210
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:40:42Z · advance · build → test · native:verifying ^t-3c4747
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - gate: native:verifying
  - revision: 3cafb4f2946ffa8e603118d51fc1a4a26847b210
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:40:42Z · advance · test → accept · native:verifying ^t-17d4a9
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - gate: native:verifying
  - revision: 3cafb4f2946ffa8e603118d51fc1a4a26847b210
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:44:10Z · direct-native-write · accept → accept · make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee's lifecycle records changed outside Chough: state.json changed, verification.json changed, verification-attempts.json changed; state stays verifying ^t-bc691e
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - revision: 7c29712b40871d8a34654a5691887292fffb4c64
  - direct_write:
    - change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
    - files:
      - state.json: changed
      - verification.json: changed
      - verification-attempts.json: changed
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:44:10Z · direct-native-write · accept → accept · make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee's lifecycle records changed outside Chough: review.json added, review-attempts.json added; state stays verifying ^t-764eab
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - revision: 7c29712b40871d8a34654a5691887292fffb4c64
  - direct_write:
    - change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
    - files:
      - review.json: added
      - review-attempts.json: added
    - before_state: verifying
    - after_state: verifying
  - by: unknown agent (hc t1vm)
- 2026-12-13T17:44:10Z · advance · accept → done · native:archived ^t-2ecc55
  - native_change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
  - gate: native:archived
  - revision: 7c29712b40871d8a34654a5691887292fffb4c64
  - by: unknown agent (hc t1vm)
