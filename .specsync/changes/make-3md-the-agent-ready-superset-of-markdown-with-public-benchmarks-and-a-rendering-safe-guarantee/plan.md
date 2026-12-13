---
change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
artifact: plan
---

# Plan

## Approach

Definition-first: land the normative superset guarantee (REQ-ThreeMD-047) and the
public-evidence requirement (REQ-ThreeMD-048) in the ThreeMD spec, then build the
measurement to satisfy it. Reuse the established bench discipline (generator-pinned
inputs with SHA-256 assertions, METRIC-style output, warm-up plus median sampling)
rather than inventing a new one, and extend it across the three language
implementations. Plane-selection latency is measured through the existing public
APIs (parse the whole document, select the plane) so this change needs no library
API work; the dedicated partial-read API is the follow-up change this motivates.

## Out of scope

- The plane-addressed JSON/binary export API itself (follow-up change, all three
  languages at parity per Leif's choice).
- Per-tool settings in HI, SpecSync, and Chough to emit 3md-structured files
  (separate repos, separate changes; captured as LIBRARIES-11 intent only).
- Any library API, grammar, serializer, validation, or fixture change.
- Publishing packages, versions, releases, or CI workflow changes.

## Steps

1. Spec delta: add REQ-ThreeMD-047 and REQ-ThreeMD-048 to
   specs/ThreeMD/ThreeMD.spec.md; record deltas/ThreeMD.md; specsync check green.
2. Rendering-safety evidence: render a chosen committed 3md document through a
   plain markdown renderer; commit the verbatim output with renderer and version.
3. Corpus generator: deterministic multi-plane document generator (>= 10,000
   lines, thousands of planes, SHA-256 asserted on regeneration).
4. Harness: scripts/bench/public/ with one entry command; per-language measurement
   programs (Swift SPM executable, TypeScript built package in Node, Rust bench
   crate) emitting text parse, text encode, kind-2 decode, kind-2 encode, and
   plane-selection latency with correctness assertions.
5. Evidence run: two runs on the recording machine; commit numbers with hardware,
   toolchain versions, input pins, and the observed jitter band.
6. README agent-access pitch section quoting only committed evidence.
7. Verify lane green; chough change check --commit; review gate for Leif.

## Risks

- Overstated public claims: mitigated by committed pins, two-run jitter bands, and
  a README section restricted to committed numbers.
- Slow-language numbers could read as discouraging: reported honestly as measured;
  the pitch leads with the format story, not the fastest column.
- Generator corpus drift: SHA-256 assertions make regeneration deterministic; the
  large input follows the existing committed-vs-generated bench convention.
- Scope creep into the export API: explicitly out of scope above; the follow-up
  change owns it.

## Constraints consulted

- hi/libraries.md LIBRARIES-1 (cross-language interchange), LIBRARIES-8 (format
  changes land in all languages), LIBRARIES-9 (benchmark discipline: pinned
  generators, byte-identical conformance), LIBRARIES-10 and LIBRARIES-11 (this
  vision and its rendering-safety constraint, Leif pi chat 2026-12-13).
- SPEC.md frozen 1.0 grammar: unchanged by this scope.
- .auto/prompt.md bench discipline: generator-pinned inputs only, no hand-made
  inputs, honest harness.
- Repository verify lane and Trust gate must stay green; no gate weakened.
