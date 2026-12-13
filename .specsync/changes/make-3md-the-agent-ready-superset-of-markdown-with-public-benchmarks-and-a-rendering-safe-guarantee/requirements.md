---
change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
artifact: requirements
---

# Requirements

## MODIFIED

### REQUIREMENT REQ-ThreeMD-047
A 3md text document SHALL be a strict superset of markdown: its text form is always
valid, human-renderable markdown, its format identity is the frontmatter magic
marker and never the file extension, and its structure (planes, labels, axes) is
additive metadata that a markdown renderer degrades to readable text rather than
noise.

Acceptance Criteria
- The ThreeMD canonical spec states the superset guarantee normatively, including
  the extension-independence of format identity.
- A rendering-safety evidence file records, for a real committed 3md document, what
  a plain markdown renderer shows: the frontmatter block, the `@plane` directive
  lines, and the rendered bodies.
- No grammar, parser, serializer, or fixture change; the guarantee documents
  behavior every implementation already has.

## ADDED

### REQUIREMENT REQ-ThreeMD-048
The repository SHALL publish reproducible performance evidence for agent-scale 3md
access: whole-document text and binary throughput per language, and plane-selection
latency on a large multi-plane document, measured through the existing public APIs.

Acceptance Criteria
- A committed harness regenerates its inputs from generators with SHA-256 pins
  (the established bench discipline) including a multi-plane document of at least
  10,000 lines that mirrors the stated agent-access story.
- The harness measures, for each of Swift, TypeScript, and Rust: text parse, text
  encode, binary kind-2 decode, binary kind-2 encode, and the time to obtain one
  named plane from the large document by parsing with the existing public API and
  selecting the plane.
- One documented command reproduces the full measurement; the numbers are committed
  under docs/evidence with their input pins and the toolchain versions that
  produced them.
- Reported numbers are honest per-language measurements; no normalization,
  cherry-picked runs, or machine-specific tuning beyond what the committed harness
  itself does (warm-up passes, median of samples).
- The README gains an agent-access pitch section whose claims are exactly the
  committed evidence numbers.
