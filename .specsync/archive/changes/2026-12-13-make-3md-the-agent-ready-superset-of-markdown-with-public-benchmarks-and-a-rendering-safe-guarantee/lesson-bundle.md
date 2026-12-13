# Lesson bundle: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
- **Kind**: Feature
- **Specs**: ThreeMD
- **Paths**: specs/ThreeMD/ThreeMD.spec.md, README.md, docs/evidence/agent-speed-3md/, scripts/bench/public/ (new harness; may reuse the generator discipline of scripts/bench/rust-bench), hi/libraries.md (criteria LIBRARIES-10/11 already captured)
- **Acceptance**: Observable outcomes: (1) The ThreeMD spec states the superset guarantee normatively: a 3md text document is always valid, human-renderable markdown; format identity is the frontmatter magic marker, never the file extension; structure is additive. (2) A committed, generator-pinned public benchmark harness measures, per language (Swift, TypeScript, Rust): whole-document text parse and encode throughput, binary kind-2 decode/encode throughput, and plane-selection latency (obtain one plane from a large multi-plane document through the existing public API) on a corpus that includes a 10,000+-line multi-plane document mirroring the agent-access story. (3) Committed evidence under docs/evidence records the measured numbers with their generator inputs and SHA-256 pins, reproducible by one documented command. (4) A rendering-safety evidence file shows a real 3md document rendered as plain markdown degrading to readable text (frontmatter as a short block, @plane lines as readable labels, bodies rendered natively). (5) README gains the agent-access pitch section consistent with the measured evidence. No library API, format behavior, or fixture changes.

## Evidence

- Verification commit: `daa679da7647efdfc643c7d0f23f184eadcb35cf`
- Base commit: `6bc871bcf5e9592b84e4af729c5c0b527a3bc553`
- Verified by: `specsync check --spec ThreeMD`

## From the change's context.md

# Context

Leif's stated vision (pi chat, 2026-12-13, captured as criteria LIBRARIES-10 and
LIBRARIES-11 in hi/libraries.md): 3md should become the standard human+agent file
format. A 10,000-line markdown file is difficult for an agent to parse and read; a
10,000- or 100,000-line 3md file split across planes lets an agent export as JSON or
binary and index into it (for example planes 500 and 6,000) to get exactly the
context it needs.

Two facts shape the design:

1. The speed engine exists. The Rust library (PR #102, merged 2026-12-13) parses text
   at ~1.7 GiB/s and decodes binary kind-2 at ~1.5 GiB/s on the committed
   performance-gate inputs. Swift and TypeScript implement the same format but are
   not tuned to that level. Nothing public tells this story with reproducible numbers.
2. The rendering concern is real but solvable without a second format. A 3md text
   document is markdown plus a frontmatter magic marker plus `@plane` directive
   lines; a plain markdown renderer shows the frontmatter as a short block, shows
   each `@plane` line as a readable label, and renders every body natively. The
   friction is the `.3md` extension (hosted forges do not render it), not the
   syntax. The resolution: format identity is the frontmatter magic marker, never
   the file extension, and a 3md text document is always valid, human-renderable
   markdown. Structure is additive; nothing is littered because there is no
   separate format to litter with.

Leif's constraints, verbatim in substance: do not force people to use 3md when they
do not know it; agent-generated files (specs and similar) are good candidates for 3md
structure; humans must always be able to read the result, because a markdown README
won't render a `.3md` file as nicely as markdown. Chosen first build: public speed
benchmarks. Chosen JSON surface owner (for the follow-up change): all three
languages at parity.

Out of scope here (separate future changes): the plane-addressed JSON/binary export
API itself, and per-tool settings in HI/SpecSync/Chough to emit 3md-structured files.
This change lays the normative guarantee and the measured public story they stand on.

## From the change's testing.md

# Testing

- The generator asserts SHA-256 of every input it produces; regenerating twice
  yields byte-identical files (established bench discipline, reused not reinvented).
- The harness is run twice on the recording machine; the committed evidence reports
  both runs and the observed jitter band, so a reader can see the noise floor
  rather than a single lucky number.
- Plane-selection correctness: the harness's selection step verifies the extracted
  plane's label and body against the generator's known content (the benchmark would
  fail rather than report a fast wrong answer).
- Rendering-safety evidence is a captured artifact, not an assertion: the actual
  plain-markdown rendering of a committed 3md document is committed verbatim with
  the renderer and version named, so any reader can reproduce or dispute it.
- The full repository verify lane (lint, build, Swift, js, rust, interchange,
  element-bundle, editor) passes on the final head; `specsync check` with strict
  contract coverage passes.
- No conformance fixture, interchange vector, grammar rule, or library test is
  modified by this change; the test suites must pass unmodified.

## Requirement evidence

| Requirement | Canonical requirement | Planned tests | Evidence |
|---|---|---|---|
| Superset guarantee | REQ-ThreeMD-047 | Rendering-safety capture through markdown-it-py (CommonMark) of the committed `Examples/3md-in-3md.3md`; `specsync check --strict` green with the materialized requirement | Done — docs/evidence/agent-speed-3md/rendering-safety.md, generated by scripts/bench/public/render_safety.py |
| Public performance evidence | REQ-ThreeMD-048 | Generator SHA-256 assertion plus byte-identity across two runs; `run-all.sh --samples 5` executed twice with both runs committed; plane-selection correctness asserted in all three language programs (the benchmark fails rather than reporting a fast wrong plane) | Done — docs/evidence/agent-speed-3md/benchmark-2026-12-13.md (two runs, spread reported) |

## Where these lessons go

- `specs/ThreeMD/context.md`
