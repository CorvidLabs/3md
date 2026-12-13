---
change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
artifact: docs
---

# Docs

- `specs/ThreeMD/ThreeMD.spec.md`: REQ-ThreeMD-047 (superset guarantee) and
  REQ-ThreeMD-048 (public performance evidence), in the existing requirement style.
- `README.md`: a short "3md for agents" section — the plane-addressing story, the
  committed measured numbers (per language, honestly), the superset guarantee in one
  paragraph, and a link to the evidence directory. Written for a reader who has
  never heard of 3md.
- `docs/evidence/agent-speed-3md/`: the committed numbers with hardware, toolchain
  versions, input pins, and both runs' jitter; plus `rendering-safety.md` with the
  verbatim plain-markdown rendering of a committed 3md document.
- `scripts/bench/public/`: a README naming the one entry command, what each metric
  means, and the reproduction steps.

No user-facing documentation outside this repository changes in this scope.
