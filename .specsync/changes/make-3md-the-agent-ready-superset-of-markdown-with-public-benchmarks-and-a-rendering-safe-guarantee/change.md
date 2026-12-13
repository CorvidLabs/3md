---
id: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
state: verifying
type: feature
base_commit: 6bc871bcf5e9592b84e4af729c5c0b527a3bc553
---

# Make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee

## Intent

make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee

## Affected Canonical Specs

- `ThreeMD`

## Acceptance Criteria

- Observable outcomes: (1) The ThreeMD spec states the superset guarantee normatively: a 3md text document is always valid, human-renderable markdown; format identity is the frontmatter magic marker, never the file extension; structure is additive. (2) A committed, generator-pinned public benchmark harness measures, per language (Swift, TypeScript, Rust): whole-document text parse and encode throughput, binary kind-2 decode/encode throughput, and plane-selection latency (obtain one plane from a large multi-plane document through the existing public API) on a corpus that includes a 10,000+-line multi-plane document mirroring the agent-access story. (3) Committed evidence under docs/evidence records the measured numbers with their generator inputs and SHA-256 pins, reproducible by one documented command. (4) A rendering-safety evidence file shows a real 3md document rendered as plain markdown degrading to readable text (frontmatter as a short block, @plane lines as readable labels, bodies rendered natively). (5) README gains the agent-access pitch section consistent with the measured evidence. No library API, format behavior, or fixture changes.

## No-spec Rationale

Not applicable
