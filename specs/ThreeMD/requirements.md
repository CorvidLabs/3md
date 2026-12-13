---
spec: ThreeMD.spec.md
---

# ThreeMD Requirements

These requirements describe the ThreeMD Swift module: a parser and serializer
for the 3md file format. They are traceable against `SPEC.md` (the format
definition) and the implementation in `Sources/ThreeMD/`. Each requirement is
numbered so tests and reviews can reference it directly.

## User Stories

- As a developer, I want to parse `.3md` source text into a typed `Document` of
  `Plane` values so I can read a stacked Markdown file programmatically.
- As a developer, I want to render a `Document` back to 3md text that re-parses
  to an equal document so I can edit and persist files without drift.
- As a developer, I want clear, typed errors when source is malformed so I can
  report exactly what went wrong and where.
- As a tool author, I want to know what the Z axis means and how planes are
  ordered so I can lay a document out correctly.
- As a developer, I want bounded general-document binary storage without
  changing the existing text grammar or application-specific readers.
- As a developer, I want a self-contained library of reusable named documents
  with explicit references, safe graph validation and no automatic external I/O.
- As a developer, I want binary documents that load several times faster than
  bounded text decoding, without building or parsing text, and that decode to
  exactly the document their canonical text gives in every language.
- As a developer whose consumers still run ThreeMD 2.0, I want an explicit
  writer for the 2.0 binary bytes and a header inspection that tells me which
  payload kind a file holds.

## Acceptance Criteria

### Functional Requirements

### REQ-threemd-001

`Parser.parse` SHALL require a complete frontmatter block and report missing or unclosed fences with typed parse errors.

Acceptance Criteria

- `Parser.parse` requires a frontmatter block:
  a line containing exactly `---`, zero or more content lines, and a closing
  line containing exactly `---`. Leading blank lines before the opening fence
  are skipped. A source with no opening `---` throws
  `ParseError.missingFrontmatter`. A frontmatter block that is never closed
  throws `ParseError.invalidFrontmatter`.

### REQ-threemd-002

Frontmatter SHALL declare a non-empty `3md` value that is stored as `Document.version`.

Acceptance Criteria

- Frontmatter MUST declare a `3md` key whose
  value is non-empty. Its presence is the format's magic marker. The value is
  stored as `Document.version`. A missing or empty `3md` value throws
  `ParseError.missingVersion`.

### REQ-threemd-003

The parser SHALL read frontmatter as case-insensitive `key: value` pairs while rejecting malformed content lines.

Acceptance Criteria

- Inside the fences, content lines are
  `key: value` pairs split on the first `:`. Blank lines and lines beginning
  with `#` are ignored. A non-blank, non-comment line with no `:` throws
  `ParseError.invalidFrontmatter`. Keys are matched case-insensitively. Values
  are trimmed, and a matching pair of surrounding single or double quotes is
  stripped.

### REQ-threemd-004

The parser SHALL normalize the optional `axis` value and default it to `Axis.layer` when absent.

Acceptance Criteria

- The optional `axis` key sets
  `Document.axis`. The `Axis` value trims and lowercases its raw string, so
  `axis` is normalized. When no `axis` key is present, the axis defaults to
  `Axis.layer`. Any axis string is permitted; `time`, `depth`, `layer`,
  `frame`, and `space` are provided as named constants.

### REQ-threemd-005

The parser SHALL map reserved frontmatter keys to document fields and preserve every other key in `Document.metadata`.

Acceptance Criteria

- The keys `3md`, `axis`, and
  `title` are reserved. `title` populates the optional `Document.title`. Every
  other frontmatter key is preserved verbatim in `Document.metadata` as a
  `[String: String]` pair.

### REQ-threemd-006

The parser SHALL recognize `@plane` directives and parse their quoted or unquoted `key=value` attributes.

Acceptance Criteria

- A plane begins with a line whose first
  whitespace-delimited token is `@plane`, followed by space-separated
  `key=value` attributes. A token with no `=`, or with an empty key, throws
  `ParseError.invalidPlaneDirective`. Attribute keys are lowercased. Attribute
  values may be quoted with single or double quotes; the tokenizer keeps quoted
  spans intact so a value may contain spaces, and surrounding quotes are
  stripped.

### REQ-threemd-007

Every explicit plane SHALL provide a numeric `z` attribute, including support for negative and decimal positions.

Acceptance Criteria

- Each `@plane` directive MUST carry a `z`
  attribute. A directive with no `z` throws
  `ParseError.missingPlanePosition(line:)`. A `z` value that does not parse as a
  `Double` throws `ParseError.invalidPlaneDirective(line:detail:)`. Numbers may
  be integer or decimal and may be negative. ASCII decimal validation scans
  linearly and retains optional signs, fractions and exponents; malformed
  suffixes cannot cause regular-expression backtracking.

### REQ-threemd-008

Plane directives SHALL parse optional numeric `x` and `y`, optional `label`, and preserve non-reserved attributes.

Acceptance Criteria

- The `x` and `y`
  attributes are optional in-plane offsets; when present each MUST parse as a
  `Double` or `ParseError.invalidPlaneDirective` is thrown. `label` is an
  optional human-readable string. The reserved plane attributes are `z`, `x`,
  `y`, and `label`; every other attribute is preserved in `Plane.attributes` as
  a `[String: String]` pair.

### REQ-threemd-009

The parser SHALL assign trimmed Markdown bodies to their planes and preserve pre-plane Markdown as the document preamble.

Acceptance Criteria

- Every line after a directive, up
  to the next `@plane` directive or end of file, is that plane's Markdown body.
  Leading and trailing blank lines of a body are trimmed; an all-whitespace
  body collapses to an empty string. Markdown that appears after the
  frontmatter but before the first `@plane` directive is the document preamble,
  stored in the optional `Document.preamble` with the same blank-line trimming.

### REQ-threemd-010

A frontmatter document with non-empty content and no directive SHALL parse as one implicit plane at `z = 0`.

Acceptance Criteria

- A document with frontmatter but no
  `@plane` directives whose remaining content is non-empty parses as exactly one
  implicit plane at `z = 0`, with that content as the plane body and a `nil`
  preamble. This makes a plain Markdown file with a 3md frontmatter header a
  valid one-plane document.

### REQ-threemd-011

The parser SHALL reject duplicate plane `z` values with `ParseError.duplicatePlane(z:)`.

Acceptance Criteria

- No two planes in a document may share the
  same `z` value. A repeated `z` throws `ParseError.duplicatePlane(z:)`.

### REQ-threemd-012

`Document` SHALL preserve source plane order while providing ascending-Z lookup and sorting helpers.

Acceptance Criteria

- `Document.planes` holds planes in source
  order. `Document.planesByZ` returns them sorted by ascending `z`, and
  `Document.plane(atZ:)` returns the first plane whose `z` equals the argument,
  or `nil`.

### REQ-threemd-013

`Serializer.render` SHALL emit deterministic frontmatter, plane directives, attributes, and non-empty bodies.

Acceptance Criteria

- `Serializer.render` produces 3md text. It always
  emits a frontmatter block with `3md` and `axis` lines, then `title` when set,
  then metadata keys sorted alphabetically. For each plane it emits an `@plane`
  directive (`z`, then `label`, `x`, `y` when set, then extra attributes sorted
  alphabetically) followed by the non-empty body. Whole-number doubles render as
  integers; `label` and extra attribute values are always quoted, and embedded
  double quotes are escaped.

### REQ-threemd-014

Serialization output SHALL parse back to an equal document for representable content, including lossless scalar quoting.

Acceptance Criteria

- Serializing a representable `Document` and parsing the result yields
  an equal document, including literal apostrophes, quotes and scalar edge whitespace.

### REQ-threemd-015

Parsing SHALL normalize Windows CRLF line endings to LF before processing.

Acceptance Criteria

- Parsing normalizes `\r\n` to `\n`
  before processing, so Windows and Unix line endings parse identically.

### Non-Functional Requirements

### REQ-threemd-016

The module SHALL build under Swift 6 strict concurrency for supported Apple platforms, Linux, and Windows.

Acceptance Criteria

- The module builds under Swift 6 strict
  concurrency and targets all supported Apple platforms, Linux, and Windows. It
  relies only on portable Foundation string handling.

### REQ-threemd-017

Public model and service types SHALL provide the documented `Sendable`, value, coding, hashing, and error conformances.

Acceptance Criteria

- `Axis`, `Plane`, `Document`, `ParseError`,
  `Parser`, and `Serializer` are `Sendable`. `Axis`, `Plane`, and `Document`
  are immutable value types that are also `Hashable` and `Codable`;
  `ParseError` is `Equatable`.

### REQ-threemd-018

Library code SHALL handle optionals and conversions without force unwraps, `try!`, or `as!`.

Acceptance Criteria

- Library code uses no force unwraps, `try!`, or
  `as!`. Optionals and failable conversions are handled with `guard` and typed
  throws.

### REQ-threemd-019

The ThreeMD module SHALL depend only on Foundation and no third-party packages.

Acceptance Criteria

- The module depends only on
  Foundation. No third-party packages are used.

### REQ-threemd-020

Parsing SHALL be pure and serialization SHALL order metadata and extra attributes deterministically.

Acceptance Criteria

- Parsing is pure: the same
  input always yields the same `Document`. Serialization is deterministic,
  ordering metadata and extra attributes alphabetically so output is stable.

The original text-surface requirements above retain their stable IDs. The
approved storage/composition delta adds separately versioned Swift APIs; its
optional system Compression use does not introduce a third-party package or
change the portable text-parser dependency contract. The workflow-v2 check
materializes REQ-ThreeMD-021 through REQ-ThreeMD-025 from the approved delta.

## Constraints

- The format definition in `SPEC.md` is authoritative; this module implements
  the frozen 1.0 text grammar and the additive 1.2 storage/composition
  specification. SPEC.md 1.2 adds the structured document payload (payload
  kind 2, section 11.3) inside the unchanged version 1 container; sections 1 to
  10 do not change.
- ThreeMD 2.1 is additive: no public enum gains a case, no existing signature
  changes and no error code is added. The one behavior change is that
  `.binary(compression:)` writes payload kind 2; `encodeTextContainer` writes the
  2.0 kind-1 bytes, and every 2.0 `.3mdb` file stays readable and
  byte-unchanged.
- Kind-2 keys are ordered by raw UTF-8 bytes and strings are stored verbatim, so
  written bytes never depend on Unicode data. Acceptance depends on Unicode data
  only where 2.0 text validation does; cross-port agreement is guaranteed for
  strings of code points assigned in Unicode 13.0 on the pinned CI toolchains.
- Every port trims with the frozen whitespace set W of SPEC.md 11.3.6 (U+0009,
  U+0020, U+00A0, U+1680, U+2000 to U+200B, U+202F, U+205F, U+3000), not the
  platform's character tables.
- The 2.1 `validate` is the 2.0 `validate` with two corrections only: Rust spells
  canonical numbers with the shortest round-trip digits (2.0 misspelled 92
  powers of two), and Swift trims with W instead of `CharacterSet.whitespaces`.
- Frontmatter is parsed line-by-line as simple `key: value` pairs, not as full
  YAML. Nested structures, lists, and multi-line values are not supported.
- Existing parser signatures and frozen syntax stay unchanged. Narrow interchange
  repairs align Unicode whitespace/source-key behavior and make legacy scalar
  quoting faithful. The canonical writer quotes every scalar and requires a
  faithful semantic round trip.
- `z`, `x`, and `y` are parsed as `Double`, so they carry double-precision
  range and rounding.

## Out of Scope

- Changes to the existing Markdown/HTML renderers. The TypeScript link extractor
  is repaired to follow the existing shared grammar without arbitrary truncation.
- External transclusion, inline model embeds, and application-specific placement,
  automatic flattening, voxel interpretation or timing behavior.
- Hosted binary/composition viewer features. The libraries now have the approved
  portable TypeScript/Rust implementations and a separate interchange gate.
- Validation of axis semantics; the axis label is treated as free metadata.
- Networking, file I/O, and any rendering or viewer behavior.
- Payload kind 3 (a structured composition payload), a key-table layout, an
  indexed archive for partial loading, a lazy or partial-access decode API and a
  portable LZFSE backend. Kind 3 is reserved and rejected; the others need a
  later specification revision.

### REQ-ThreeMD-021

The ThreeMD library SHALL round-trip general Document values through a separately versioned binary envelope with portable uncompressed storage and optional conditional Apple LZFSE while retaining existing text grammar and Parser/Serializer behavior.

Acceptance Criteria
- General Unicode, mixed-axis, metadata and finite-coordinate documents round-trip through uncompressed binary and text storage.
- Apple LZFSE round-trips where available and fails explicitly where unsupported.
- The new binary marker is disjoint from Rook's existing voxel-specific 3MDB marker.

### REQ-ThreeMD-022

Storage SHALL validate finite unique positions, serializable values, declared allocation limits, exact lengths, CRC32 integrity, full compression stream consumption and cooperative cancellation without partial output.

Acceptance Criteria
- Fixed header and CRC vectors are independently inspected.
- Corrupt, truncated, trailing, concatenated, oversized, unsupported and cancelled inputs fail predictably.
- Malformed decimal tokens within the byte limits are rejected with linear
  lexical work. Cancellation detected after a failing text parse takes priority
  over conversion of its `ParseError` to a storage validation failure.
- Existing text-parser conformance vectors remain unchanged.

### REQ-ThreeMD-023

Composition SHALL store a root and unique named Document definitions with explicit in-memory references and validate every node, including unused definitions, for safe IDs, target existence, cycles, bounded depth, unique bytes, references and traversal occurrences.

Acceptance Criteria
- Repeated and nested references serialize one definition per ID and preserve generic attributes and mixed axes.
- Missing targets, duplicate IDs, unused-node cycles, depth/byte/reference/occurrence overflow and cancellation fail without partial results.
- Resolution continues after imported original files are removed and never reads filesystem or network paths.

### REQ-ThreeMD-024

The composition codec SHALL use existing 3md syntax and a strict versioned JSON manifest without imposing voxel interpretation or automatic flattening, and its profile Document SHALL also be supported by binary storage.

Acceptance Criteria
- Unknown and duplicate JSON fields and invalid outer-profile structure are rejected.
- Canonical profile round-trips preserve root, definitions and reference order.
- A composition profile survives generic binary wrapping with all referenced definitions intact.

### REQ-ThreeMD-025

Meaningful changes SHALL remain governed by SpecSync 6.0.0 workflow-v2 definition and actual later verification/review/finalization evidence, with immutable Trust 1.2.2 retaining the existing verification lane and risk/provenance policies.

Acceptance Criteria
- The recorded definition accurately cites Leif's direct scope approval with a delegated agent actor and no claim of human implementation review.
- Strict SpecSync coverage and the existing cross-language native checks are executed by the root verification lane.
- Managed agent rules are updated only with Trust adopt; historical evidence is not fabricated or rewritten, and unavailable signer authority is reported without weakening Attest policy.

### REQ-ThreeMD-026

The library SHALL expose optional stable plane identities and per-owning-entry reference identities through the preserved namespaced 3md-id attribute without changing frozen text parsing, legacy z links or composition definition IDs.

Acceptance Criteria
- Identity-aware validation reports empty, unsafe or duplicate IDs with an exact plane path.
- Text and supported binary round trips preserve IDs and arbitrary existing metadata.
- Explicit adoption preserves valid existing IDs and assigns missing identities without interpreting ordinary id attributes.
- Identity-aware edits can change a plane coordinate, source order or reference target without changing its ID.

### REQ-ThreeMD-027

Typed document and composition patches SHALL be immutable Sendable values applied transactionally with exact canonical-content revision comparison and bounded operation counts.

Acceptance Criteria
- Insert, remove, replace and reorder operations target stable IDs and preserve unrelated content.
- Invalid operations, final duplicate positions or reference graphs, stale expected content and cancellation return no partial document or composition.
- Existing no-ID documents remain parseable and identities can be explicitly assigned before ID-targeted edits.

### REQ-ThreeMD-028

Additive diagnostics SHALL expose stable codes, explanatory text and available source line or plane/reference paths without changing existing ParseError cases.

Acceptance Criteria
- Parse failures reuse actual line evidence and never invent a line for value-only diagnostics.
- Identity and patch failures identify the offending plane or operation.
- Diagnostics preserve legacy parser and serializer behavior and do not perform external I/O.

### REQ-ThreeMD-029

Release preparation SHALL publish accurate capability, compatibility and migration documentation while preserving current text conformance and historical lifecycle evidence.

Acceptance Criteria
- New editing and binary/composition APIs are declared Swift-first until other implementations support them.
- No library release/tag, protection change or signer claim is invented.
- Existing format/source APIs remain compatible and later indexed storage, materials and timing remain labeled planned.

### REQ-ThreeMD-030

TypeScript and Rust SHALL expose bounded general-document uncompressed binary and self-contained composition APIs compatible with the Swift format.

Acceptance Criteria
- Readers identify complete magic and enforce exact streams, CRC, UTF-8 and allocation limits.
- Unsupported compression is explicit; LZFSE is unavailable without a platform backend.
- Rust may use exact unicode-normalization 0.1.25 solely for canonical key comparison; no compression dependency is introduced. This records the reviewed Unicode parity repair to the original dependency-free plan.
- Composition validates strict duplicate-aware JSON, all definitions and graph budgets without external I/O.

### REQ-ThreeMD-031

TypeScript and Rust SHALL expose namespaced stable identities, exact canonical-byte revision snapshots, atomic typed patches and bounded structured diagnostics.

Acceptance Criteria
- IDs survive metadata/body/order/position/target edits and legacy id metadata stays opaque.
- Final-only validation supports coordinated swaps and invalid later operations publish no partial result.
- Exact stale revisions, budgets and cooperative cancellation reject safely.
- Diagnostics retain actual line/path evidence and preflight work before expensive validation.

### REQ-ThreeMD-032

All language implementations SHALL share verified portable extension vectors and accurate capability contracts while preserving existing text conformance.

Acceptance Criteria
- Shared vectors exercise canonical numeric and Unicode edge cases, fixed envelopes, composition and identities in Swift, TypeScript and Rust.
- Existing parser/serializer APIs, conformance vectors, viewer behavior and historical archives remain unchanged. The generated web bundle may refresh deterministic compiler output from the new module graph; element/dist stays untouched.
- Complete pinned Trust and strict SpecSync pass with actual scoped agent review and honest provenance limits.
- PRs remain open for Leif and no release or Sculpt dependency migration occurs.

### REQ-ThreeMD-033

Swift, TypeScript and Rust SHALL import and export one another's representable readable documents, canonical text, portable uncompressed binary and self-contained composition profiles without losing supported content or references.

Acceptance Criteria
- Every producer's canonical document and composition output is imported by all three languages and re-exported to identical canonical bytes.
- Finite coordinates, Unicode spelling, quoting, source order, metadata, identities, revisions and graph references survive. Signed zero follows the existing canonical normalization to zero.
- Confirmed grammar interpretation differences are repaired without changing public parser signatures or the frozen grammar; all existing valid and invalid vectors remain mandatory.
- Optional Apple LZFSE is explicitly distinguished from portable text/uncompressed binary.

### REQ-ThreeMD-034

The repository SHALL execute a bounded mandatory public-API interchange matrix in its verification lane, including built JavaScript package execution in Node and no silently skipped manifest cases.

Acceptance Criteria
- A Swift development coordinator drives Swift, TypeScript and Rust adapters for all nine producer/consumer pairs with fixed byte goldens, generated numeric/Unicode cases, imported identity edits and hostile inputs.
- Canonical/profile/binary bytes and semantic numeric fields are checked with exact byte/bit comparisons under the existing zero normalization.
- JavaScript typechecking, declaration builds and package runtime execution are required, alongside all existing language, bundle and editor gates.
- Test transport is development-only, performs no library I/O, and does not establish a public snapshot/patch JSON format or an exhaustive all-input parity claim.

### REQ-ThreeMD-035

The library SHALL provide glyph-ledger composition of supplied files and portable self-contained bundling in Swift, TypeScript and Rust under docs/FILE-COMPOSITION.md. Resolution SHALL preserve document semantics, identities, nested references and shared children, and refuse invalid paths, missing files, cycles, resource overflow and cancellation atomically. Core SHALL perform no file or network I/O. Existing grammar, container and composition profile versions SHALL remain.

Acceptance Criteria:
- Resolve repeated/nested text and binary child files once per normalized path.
- Preserve document/plane identities and opaque reference attributes.
- Portable text/binary bundles reopen without source folders.
- Shared fixtures and all nine writer/reader pairs pass.

### REQ-ThreeMD-036

The Swift, TypeScript and Rust linked-composition resolvers SHALL resolve ledger references without work or memory that grows with the containing file's path, SHALL refuse a ledger edge whose source-file attribute cannot fit the caller's reference attribute byte bound while resolving it, after record-bound and path-grammar refusals and before cycle, depth and missing-file refusals for that reference, and SHALL produce the same results and refusal categories for caller limits, refusal order, path grammar, ledger escapes, cycles and the cached-subtree discovery ceiling, verified through shared files interchange cases in all nine writer/reader pairs. Cancellation during resolution SHALL publish no partial result. The libraries SHALL remain free of file, process and network I/O, and grammar, container, profile and public signatures SHALL remain unchanged. The libraries SHALL build and pass their suites on Linux; Windows execution remains unverified unless separately established.

Acceptance Criteria:
- A multi-megabyte containing directory with thousands of references resolves or refuses quickly in all three ports.
- Lowered-limit, refusal-order, path-grammar, escape, cycle, ceiling, attribute-bound and rebundle cases pass identically in all nine pairs.
- Swift and Rust cancellation during a running resolution returns cancellation with no result.
- A Linux CI job runs all three suites and the interchange.

### REQ-ThreeMD-044

The public docs SHALL describe ThreeMD 2.2.2 as the current library, with the text file and binary named as the two saves, and SHALL name Kind 1 as deprecated. They SHALL say tag `v2.2.2` is `33f04d0` and the GitHub release is published. They SHALL say npm serves `@corvidlabs/threemd` and `@corvidlabs/three-md-element` at 2.2.2 and crates.io serves `threemd` 2.2.2. They SHALL say the Homebrew formula update awaits the tap secret and the cargo-publish workflow awaits its token. They SHALL describe the Rust throughput release (3.1x parse, 4.7x encode vs 2.2.1) and the scoped unsafe policy.

Acceptance Criteria:

- The README leads with ThreeMD 2.2.2, the text file, binary, and Kind 1 as deprecated, and says tag `v2.2.2` and the GitHub release are published.
- Install docs say npm `@corvidlabs/threemd` 2.2.2 is published, crates.io `threemd` 2.2.2 is published, the Homebrew formula sync awaits its secret, and Swift `from: "2.2.2"` resolves from tag `v2.2.2`.
- docs.3md and web/docs.3md are byte-identical and regenerated from the .md sources.

### REQ-ThreeMD-045

The public docs SHALL identify Sculpt.3md as the nested Mac app at `apps/sculpt`, package name Rook, building against this checkout. They SHALL keep Swift, TypeScript, and Rust as the three format parsers. They SHALL NOT call the app a fourth parser or call its compact `.3mdb` the upstream binary standard.

Acceptance Criteria:
- Contributor docs name Sculpt.3md at `apps/sculpt`, package name Rook, and still require a format change in Swift, TypeScript, and Rust.
- The docs do not call the app a fourth parser and do not call compact `.3mdb` the upstream binary standard.


### REQ-ThreeMD-046

The Rust library SHALL be measurable and optimizable for parse and serialize throughput under a local, reproducible benchmark harness derived from the committed performance-gate design and generators, without changing the public API, the frozen text grammar, or any conformance or interchange result.

Acceptance Criteria:
- A local harness times legacy parse, kind-2 decode, text encode and kind-2 encode over the pinned generator inputs and the Examples corpus, and emits stable medians.
- Every kept optimization passes the full Rust conformance and interchange test suites with byte-identical results.
- Optimizations are principled code improvements, not input-specific shortcuts, and no validation is weakened.

(Materialized from the approved change `speed-up-rust-threemd-parse-and-serialize-throughput-under-an-autoresearch-benchmark-loop-libraries-9-faster-legacy`, merged as PR #102.)

### REQ-ThreeMD-048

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

### REQ-ThreeMD-047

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

### REQ-ThreeMD-037

The Swift, TypeScript and Rust libraries SHALL store a Document as payload kind 2, the structured document payload of SPEC.md section 11.3, inside the unchanged version 1 container, and SHALL decode it by the normative check order of SPEC.md 11.1 and 11.3 (D1 to D14, then Phases S, L and Q) to exactly the Document that the bounded text decode of its canonical text yields. A kind-2 file SHALL decode exactly when its Document passes the 2.1 validate under the same limits and the uncompressed container fits maximumEncodedBytes. Every Document SHALL have exactly one uncompressed kind-2 encoding, keys SHALL be stored in strictly increasing raw UTF-8 byte order, no limit field or error code SHALL be added, and decoding SHALL be bounded, cancellable and free of partial results. (Change requirements SB-01 to SB-09 and SB-12 to SB-15.)

Acceptance Criteria:
- Header byte 10 is 2 for kind 2; storage decode accepts text, kind 1 and kind 2 and reports unsupportedPayloadKind for kinds 0 and 3 to 255. D10 bounds a kind-2 declared payload length by min(maximumEncodedBytes − 40, 2 × maximumDecodedBytes) before the CRC and before any decompression allocation, and the kind check and the D10 bound both win over a corrupt CRC.
- Var, Count, Str and the four number forms follow SPEC.md 11.3.3; the payload is one DocumentRecord and its PlaneRecords with no offsets, index, string pool or padding; trailing bytes are lengthMismatch.
- A key not greater than the previous one in raw UTF-8 byte order is invalidContainer, and canonically equivalent keys in one map are invalidDocument. The frozen whitespace set W, R2, R3, R9, R7, R8, the segment rules G1 to G6 and the Phase Q directive round trip decide representability.
- For any uncompressed kind-2 input that decodes, re-encoding with .binary(.none) under the same limits returns the input bytes.
- Phase S, Phase L and Phase Q run in that order and the first failing check is reported; the canonical text metrics equal the 2.0 writer's output; the decoded value has each port's 2.0 shape.
- The differential properties P3, P5 and P6 show zero disagreements with the 2.1 validate and the bounded text decode under standard and lowered limits.
- Kind-2 failures map to the existing DocumentStorageError codes of SPEC.md 11.3.12, including the composition and file-resolver domains; only the Swift descriptions of invalidContainer and unsupportedPayloadKind change.
- Cancellation is checked at every SPEC.md 11.3.13 point with no partial result; the 65,536-plane amplification case is rejected before any Phase Q parse in under 1 second; peak memory stays under 4 times the input for the 64 MiB worst cases; count and cap arithmetic cannot overflow on 32-bit targets.

### REQ-ThreeMD-038

Storage encode with .binary(compression:) SHALL write payload kind 2 through the writer steps W1 to W6, with byte-identical uncompressed output in Swift, TypeScript and Rust for every Document that all three accept, and the new encodeTextContainer SHALL write the ThreeMD 2.0 kind-1 bytes with the 2.0 validation and error order. Text and kind-1 decoding, every committed 2.0 .3mdb file, isBinary, the error enums, the limit types and every existing signature SHALL stay unchanged; a ThreeMD 2.0 reader SHALL stop on a kind-2 file with unsupportedPayloadKind(2) before it computes the CRC. Compositions SHALL keep the readable 3md-composition-1 profile, and payload kind 3 SHALL be reserved and refused. (Change requirements SB-10, SB-11, SB-16 and SB-17.)

Acceptance Criteria:
- W1b rejects maximumEncodedBytes below 40 with oversizedInput; W2 normalizes −0 and applies each port's key rules (TypeScript merges equivalent keys after the 2.0 validateRecords pre-check and rejects lone surrogates; Rust rejects equivalent keys); W3 caps the buffer at maximumEncodedBytes − 40; W4 self-checks with the reader routine decode uses.
- LZFSE applies to kind 2 on Swift Apple platforms with the CRC over the compressed bytes and the kind-2 D10 bound; TypeScript and Rust report compressionUnavailable(lzfse).
- encodeTextContainer reproduces every committed kind-1 anchor byte for byte; every committed 2.0 .3mdb keeps its name and bytes; text and kind-1 suites pass unchanged.
- Composition decode and the file resolver accept text, kind-1 and kind-2 envelopes and children, and storage decode, composition decode and the resolver refuse kind 3 with unsupportedPayloadKind(3).

### REQ-ThreeMD-039

Swift, TypeScript and Rust SHALL add only DocumentPayloadKind (Rust payload kind constants), DocumentContainerInfo, supportedPayloadKinds, the header-only containerInfo and encodeTextContainer (Rust container_info and encode_text_container), with Sendable Swift types, Send + Sync Rust types and exactly two new TypeScript root exports, and SHALL add no lazy or partial-access API. Kind-2 bytes SHALL never depend on Unicode data, and the three ports SHALL agree on acceptance, error code and decoded value for inputs whose strings hold only Unicode 13.0 assigned code points on the pinned CI toolchains. (Change requirements SB-18 to SB-20.)

Acceptance Criteria:
- containerInfo reads at most 40 bytes, reports the raw header fields without validating them, the payload or the CRC, returns nil, null or None without the magic and throws invalidContainer when the magic is present with fewer than 40 bytes.
- The TypeScript export-surface test finds exactly DocumentPayloadKind and the DocumentContainerInfo type as new root exports; Rust re-exports the new items from lib.rs; the Swift strict-concurrency build accepts the new types as Sendable.
- scripts/structured/unicode-13.0-assigned.json (283,506 code points in 686 ranges) is committed; the fixture generator rejects anchor and vector strings outside it, and the cross-port properties P4 and P7 exclude such inputs; Unicode skew vectors run only in per-port suites.

### REQ-ThreeMD-040

The repository SHALL commit the kind-2 conformance fixtures and vectors, SHALL reproduce them byte for byte with every port's writer and with scripts/structured/generate.mjs --check in the verify lane, SHALL run the differential properties P1 to P8, SHALL extend the nine-pair interchange gate to protocol 3md-interchange-2 so that every reader consumes every writer's kind 1 and kind 2, SHALL prove with a ThreeMD 2.0.0 compatibility job that 2.0.0 readers stop cleanly on kind 2, and SHALL migrate every existing assertion that assumed .binary meant kind 1 without deleting a kind-1 check. (Change requirements SB-21 to SB-24 and SB-34.)

Acceptance Criteria:
- conformance/structured/ holds the 45 anchors, the 3 worked examples, manifest.json, sizes.json, vectors.json (156 vectors) and README.md; four conformance/extensions and two Examples/Extensions .structured.3mdb files sit next to their kind-1 files; every SHA-256 matches the golden manifest and every vector gives its expected code under its own limits in every port.
- P1 to P8 run at CI volume on every push and at release volume once on the release tip with zero disagreements, zero cross-port code or byte mismatches and zero re-encode failures; seeds and counts are committed to docs/evidence/release-2.1.0/fuzz.json.
- The interchange catalog has 83 cases (49 valid, 34 invalid) with textContainerFile and a kind-2 binaryFile; invalid-binary-kind expects checksumMismatch and invalid-binary-kind-3 expects unsupportedPayloadKind; the driver replays all 156 vectors under their limits, the five fixed protocol cases and structuredReplay.
- The compat-2-0 job shows the v2.0.0 adapters return unsupportedPayloadKind for the 54 anchors and expected20 for the 127 limit-free vectors, and harnesses built on the v2.0.0 libraries return expected20 for all 156 vectors under their limits.

### REQ-ThreeMD-041

Kind-2 decode SHALL take at most 0.25 of the bounded text decode time and less than the legacy parse time, and kind-1 decode at most 1.10 of the bounded text decode time, in Swift, TypeScript on Node 24 and on Bun 1.4.2, and Rust, enforced by a pinned CI performance gate whose size gate G6 always blocks. Kinds 1 and 2 SHALL use a table-driven CRC that consumes at least 8 bytes per step, Rust SHALL spell canonical numbers with the shortest round-trip digits, and Swift SHALL trim with the frozen whitespace set W. (Change requirements SB-29 to SB-33.)

Acceptance Criteria:
- On the Examples corpus aggregate, the largest and median Example, synthetic-2000 and sculpt-4096: G1 at most 0.25, G2 below 1.0, K1 at most 1.10; G6 holds for the Examples total, every Example, synthetic-2000 and sculpt-4096 and also runs in the unit tests.
- .github/workflows/perf.yml runs three runs per language and runtime on macos-15 with blocking floors and, after two committed calibration runs, blocking calibrated ceilings, and on Linux in report-only mode; a receipt from an unpinned toolchain fails the job; the perf lane is not part of verify.
- The CRC matches the check value 0xCBF43926 and a bytewise reference at every alignment; the Swift decoder no longer copies the header and payload into new Data values; every kind-1 anchor keeps its bytes.
- All 4,318 vectors of conformance/extensions/numeric-powers.json match in every port and Rust validate accepts the 92 powers of two it rejected in 2.0; a Swift test pins the 19 W scalars and the six excluded spaces.

### REQ-ThreeMD-042

Every documentation statement about binary payloads SHALL name the payload kind, and no speed ratio SHALL be quoted without its language, runtime and baseline. The work SHALL be verified on one exact tip by the verify lane, the Linux workflow and macOS suites, the compatibility job, the perf workflow, pinned Trust 1.2.2 and strict SpecSync, with release evidence committed, before 2.1.0 is released; no lifecycle, contract, risk or provenance gate SHALL be weakened. (Change requirements SB-35 and SB-36.)

Acceptance Criteria:
- docs/MIGRATION-2.1.md and docs/RELEASE-2.1.0.md exist, the CHANGELOG has a 2.1.0 entry, kind-2 speedups are quoted only against the bounded text decode and the 2.1 kind-1 decoder, and the docs drift checks pass with docs.3md and web/docs.3md regenerated.
- fledge trust verify and specsync check --strict --force --require-coverage 100 pass on the tip; evidence lives under docs/evidence/release-2.1.0/.
- js/package.json, rust/Cargo.toml and Cargo.lock, element/package.json and editor/vscode/package.json read 2.1.0, and element/README.md and editor/vscode/README.md name the 2.1.0 release.

### REQ-ThreeMD-043

The Godot 4 GDScript addon SHALL parse, serialize, store, compose, resolve linked files, and edit ThreeMD documents with the same results as the Swift, TypeScript, and Rust libraries. Canonical text, payload kind 1, and payload kind 2 SHALL be byte-identical to the committed goldens. LZFSE SHALL be reported as unavailable. The library SHALL perform no file or network I/O. A separate helper MAY read project files the caller selected. Grammar, the version 1 container, payload kinds, and the composition profile SHALL remain unchanged. No lifecycle, contract, risk, or provenance gate SHALL be weakened. (Change requirements GD-01 to GD-08.)

Acceptance Criteria:

- Headless Godot passes the shared text vectors, the 4,318 numeric-power spellings, and the Unicode key fixtures, using Unicode 17 NFC and the frozen Foundation whitespace set.
- `encode_text_container` reproduces every non-composition kind-1 document anchor, and `encode_binary` reproduces every non-composition kind-2 document anchor. Decoding either file returns the same document. LZFSE returns `compressionUnavailable`.
- Self-contained composition, glyph-ledger resolution, identities, revisions, and diagnostics match the shared fixtures.
- The interchange gate checks every writer/reader pair among the four languages.
- README and CONTRIBUTING name the addon and how to copy `addons/threemd`. A small example uses planes as game layers. The `fledge` `gdscript` task runs the headless suite.

### REQ-ThreeMD-049

The Swift, TypeScript, and Rust libraries SHALL parse and save a document of any size the process can hold, including a document larger than 64 MiB, as text and as payload kind 2. `DocumentDecodeLimits` SHALL keep its five fields and SHALL default each of them to the largest positive integer the host can use. A caller SHALL be able to set a lower positive limit. A non-positive limit SHALL be `invalidLimits`. A length or count integer SHALL use a minimal unsigned LEB128 of 1 to 10 bytes. A coordinate integer SHALL stay a 1 to 4 byte Var. Small kind-2 files SHALL stay byte-identical. Composition profile ceilings and edit budgets SHALL stay as already specified. (Change requirements UC-01 to UC-06.)

Acceptance Criteria:
- Default limits encode and decode a body of 64 MiB + 1 letters as text and as kind 2, and a document of 100,001 non-blank lines, in Swift, TypeScript, and Rust. A body of only newlines is still collapsed by the text format.
- A limit value of 5 GiB is accepted. Zero is rejected. TypeScript rejects a value above `Number.MAX_SAFE_INTEGER`.
- `80 80 80 80 01` is the length 2^28. `80 80 80 80 14` is the length 5,368,709,120. `ff ff ff ff 01` is a legal length of 2^29 − 1 and an invalid coordinate.
- The kind-2 D10 bound saturates at the host maximum.
- A local 1 GB round trip is recorded for this machine. CI does not allocate 1 GB or 5 GB.
- SPEC.md, the module spec, and the README describe this default and do not say the library stops at 64 MiB.

### REQ-ThreeMD-050

The Swift and TypeScript libraries SHALL reach the portable performance of the 2.2.2 Rust throughput loop on the committed performance-gate inputs, with no behavior, API, grammar, fixture, or strictness change. Every kept win SHALL be evidenced by a same-window balanced A/B on the committed harness, and each language's full test suite and the interchange fixtures SHALL pass unchanged. The measured Swift and TypeScript baselines and the shipped numbers SHALL be recorded in the change and its release notes.

Acceptance Criteria:

- The committed Swift harness reports text_encode above 100 MiB/s and legacy_parse above 150 MiB/s on the performance-gate inputs.
- The committed TypeScript harness reports improvement over its baseline on legacy_parse and text_encode.
- All language test suites and the interchange fixtures pass unchanged.

