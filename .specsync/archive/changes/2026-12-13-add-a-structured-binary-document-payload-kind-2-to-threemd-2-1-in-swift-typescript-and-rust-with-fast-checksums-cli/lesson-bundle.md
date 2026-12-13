# Lesson bundle: add-a-structured-binary-document-payload-kind-2-to-threemd-2-1-in-swift-typescript-and-rust-with-fast-checksums-cli

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Add a structured binary document payload (kind 2) to ThreeMD 2.1 in Swift, TypeScript and Rust, with fast checksums, CLI binary support and a performance gate
- **Kind**: Feature
- **Specs**: ThreeMD, ThreeMDCLI, ThreeMDElement
- **Paths**: SPEC.md, Sources/ThreeMD, Sources/CLI, Sources/ThreeMDInterop, Tests/ThreeMDTests, js, rust, conformance, Examples/Extensions, Examples/README.md, Examples/LinkedVillage/README.md, element/package.json, element/README.md, editor/vscode/package.json, editor/vscode/README.md, web/assets/three-md.js, specs, docs, README.md, CHANGELOG.md, ROADMAP.md, AGENTS.md, .github/workflows, fledge.toml, scripts, .gitignore, docs.3md, web/docs.3md
- **Acceptance**: ThreeMD 2.1 stores a Document as payload kind 2 (structured binary) inside the unchanged 3mdb version 1 container, specified in SPEC.md section 11.3. Swift, TypeScript and Rust write byte-identical kind-2 files and decode them to exactly the Document that decoding the same canonical text yields; validity equals the 2.0 canonical-text validation under the same limits (differential fuzz with zero disagreements). DocumentStorageFormat.binary writes kind 2, encodeTextContainer writes the 2.0 kind-1 bytes, every committed 2.0 .3mdb stays readable byte-unchanged, and 2.0 readers fail cleanly with unsupportedPayloadKind(2). Kind-2 decode is at least 4x faster than bounded text decode and faster than the legacy parser in all three languages, kind-1 decode is within 10% of bounded text decode thanks to a fast CRC, and a CI performance gate enforces this. The threemd CLI reads .3mdb, converts between text and binary and inspects containers. Keys are ordered by raw UTF-8 bytes, a lowered maximumDecodedBytes still bounds decompression, and Rust canonical numbers round-trip for all powers of two. The nine-pair interchange gate covers kind 2 and kind 1, Linux and macOS suites pass, pinned Trust 1.2.2 and strict SpecSync pass on the exact tip, and 2.1.0 is released. Compositions keep the readable profile; payload kind 3 is reserved.

## Evidence

- Verification commit: `c2ce25676169ed2de0eeb68282adcf99ea0c518a`
- Base commit: `b7ac4361bd6386dc1efebb3c0384913518435fbc`
- Verified by: `specsync check --spec ThreeMD --spec ThreeMDCLI --spec ThreeMDElement`

## From the change's context.md

# Context

## What led here

ThreeMD 2.0.0 (released 2026-10-06, tag `v2.0.0`, commit `ca2d1e3`) stores a `Document` in the general `.3mdb`
container as payload kind 1: a 40-byte header (magic `3mdbin\r\n`, container version 1, lengths, CRC-32/ISO-HDLC)
followed by the exact canonical UTF-8 text. Decoding it checks the header, runs the CRC over the whole payload and
then calls the same bounded text decoder that plain text uses.

After the release, a coverage and binary study measured 2.0.0 from an exact archive of `ca2d1e3` in Swift, TypeScript
and Rust (release builds, Mac Studio M1 Ultra, three interleaved runs per language). It found that binary never loads
faster than text:

| Language | Bounded text decode, 4.04 MB synthetic | Kind-1 binary decode | Cost of binary | Per-file median, binary ÷ text (293 Examples) |
|---|---|---|---|---|
| Swift | 296 ms | 318 ms | +7.4% | 1.06 |
| TypeScript (Node 26.10) | 186 ms | 231 ms | +24% | 1.25 |
| Rust 1.95 | 26 ms | 60 ms | +131% | 2.07 |

No Example file decoded more than 2% faster as binary in any language. Two causes:

- Kind 1 re-parses the text. The bounded text decode is itself 1.3 to 4.5 times slower than the legacy
  `parse(text)`, because it runs extra passes (a second line split, UTF-8 length counting, record checks).
- The CRC loops run at about 90 to 200 MB/s (Rust bitwise, Swift and TypeScript one table lookup per byte), so the
  checksum adds most of the binary-only cost.

The study also found that readers never check that a kind-1 payload is canonical (a BOM and CRLF text inside a valid
header decodes in all three ports), and that LZFSE (Swift only) compresses to about 27% of the text but still loads
3.6% slower than text. Test status at `ca2d1e3`: Swift 268 tests, TypeScript 157, Rust 49, all passing; the
interchange gate passed with 479 requests and 17,451 imports; Swift line coverage 95.51%, TypeScript 99.65%, Rust not
measured.

Leif (the maintainer) then asked for "a real binary format" in 2.1. Three designs were prototyped and measured, two
agent critiques examined the combined design, and a final specification package (SPEC 1.2 text, public API, test
plan, performance gate, work plan, goldens and three-language prototypes) was produced and then checked by an agent
review pass. No human reviewed the package. `research.md` has the evidence. This change carries that package into
the repository and implements it.

## Constraints

- **Byte identity.** Swift, TypeScript and Rust write byte-identical uncompressed kind-2 files for every `Document`
  that all three accept. The two documented exceptions (maps with canonically equivalent keys, and LZFSE output) stay
  out of cross-port vectors.
- **Exactness.** A kind-2 file decodes to exactly the `Document` that the bounded text decode of its canonical text
  yields, and it is valid exactly when that document passes the 2.1 `validate` under the same limits and the file fits
  `maximumEncodedBytes`.
- **2.0 files stay readable.** Text and kind 1 decode exactly as in 2.0, including leniency and every error. Every
  committed 2.0 `.3mdb` keeps its name and bytes. `encodeTextContainer` reproduces the 2.0 kind-1 bytes.
- **2.0 readers fail cleanly.** A 2.0 reader stops at the payload kind byte with `unsupportedPayloadKind(2)` before
  it computes the CRC or reads a payload byte.
- **Additive API.** No public enum gains a case, no error code is added and no existing signature changes. The one
  behavior change is that `.binary(compression:)` writes kind 2.
- **No new dependencies** beyond what the plan names. Rust keeps `unicode-normalization = "=0.1.25"` as its only
  dependency and adds `#![forbid(unsafe_code)]`. TypeScript adds no package. The development-only harnesses
  (`scripts/bench/swift`, `scripts/compat/rust`, `scripts/compat/swift`) depend only on the repository by path.
- **Purity.** Library calls stay synchronous, pure and bounded, check cancellation, return no partial result and do
  no file or network I/O.
- **Text-only surfaces.** The hosted viewer and the `<three-md>` element stay text-only. The element bundle carries
  no storage code and stays at or under 50,000 bytes.
- **LZFSE** stays an optional Apple-only backend. TypeScript and Rust report `compressionUnavailable(lzfse)`.
- **Toolchain pins.** Fledge 1.7.2, SpecSync 6.0.0 and Trust 1.2.2, as AGENTS.md describes. `fledge trust verify`
  must pass on the exact tip before the work is called complete. No lifecycle, contract, risk or provenance gate is
  weakened.
- **CI toolchains.** Swift 6.3.3, Node 24, Bun 1.4.2 and Rust 1.95, as pinned by `.github/workflows/linux.yml`; the new
  perf workflow pins the same.

## Prior attempts and what was ruled out

`research.md` has the measurements. In short:

- Kind 1 (2.0): text behind a header. It is slower than text in every language and stays only as the 2.0-compatible
  writer `encodeTextContainer`.
- Three designs were prototyped in Rust and TypeScript: "speed" (record stream plus a deduplicated string heap),
  "lazy" (container version 2, an indexed archive with block CRCs) and "simple" (flat records in document order). The
  flat layout was the fastest and the simplest to make canonical; the final design grafted onto it tagged numbers,
  exact text metrics, the Phase Q directive round trip and fast CRC loops.
- Ruled out: a lazy or partial-access API (Leif's decision), payload kind 3 in 2.1 (Leif's decision: bundles later),
  a string pool or key table, indexed and split layouts, container version 2, NFC key order in the payload, hardware
  CRC paths, compression by default, a hand-written Swift UTF-8 validator, the old G3 gate, and a separate 2.0.1
  patch release for the prerequisite fixes.

## Decisions and who made them

These decisions were made in the lead session's conversation with Leif on 2026-10-06. Leif's own words and choices
are quoted; everything else is attributed to the agent that decided it.

Leif's decisions:

| Decision | Made by |
|---|---|
| ThreeMD 2.1 gets "a real binary format", after the 2.0 study showed kind 1 loads slower than plain text | Leif |
| Structured documents now, as payload kind 2; bundles (structured compositions) later, with kind 3 reserved | Leif |
| `DocumentStorageFormat.binary` writes kind 2 by default (the 2.0 kind-1 bytes move to `encodeTextContainer`) | Leif |
| "Approve and build it" (about 21:00 MDT), an option whose description read in full: "I record the SpecSync definition under your approval, build all three ports in parallel, verify with Trust, the gate and Linux checks, open the PR, merge with your bypass, and release 2.1.0 when green." He did not pick the alternative "Approve, stop before release" | Leif |
| "The bypass" means what it meant for the 2.0.0 release: skipping main's rule that requires one approving pull request review. It never bypasses Trust, SpecSync, CI or any lifecycle, contract, risk or provenance gate | Leif (2.0.0 release choice "Merge with your bypass") |
| No lazy API | Leif |
| "ok let's move forward with this.. 2.1 is huge and is what 2.0 was ment to be" (verbatim) | Leif |

Leif did not ask to be spared further questions. After his "move forward" message the lead session told him he did
not need to do anything and that it would make the smaller calls itself; he did not object. The implementing agent
(Claude, recorded as `agent:claude`) made the following decisions on that basis. Each is open to Leif's veto:

| Decision | Made by |
|---|---|
| The fast CRC, the Rust `canonical_number` fix and the Swift frozen whitespace set ship in 2.1.0; there is no 2.0.1 | Claude, delegated |
| The Unicode guarantee is the restatement option of the specification plan: the three ports agree for strings of Unicode 13.0 code points on the pinned CI toolchains; no `platforms` minimum in `Package.swift` and no `engines` field in `js/package.json` | Claude, delegated |
| The interchange request `limits` object applies only to decoding the input; producers, adoption, edits and re-imports use standard limits | Claude, delegated |
| The plane count (S8) is checked before the line count (L5), so a kind-2 file over both limits reports `tooManyPlanes` where kind 1 reports `tooManyLines` | Claude, delegated |
| With LZFSE, the kind-2 decoded-length bound `min(Emax − 40, 2 × Dmax)` also applies, so the uncompressed container must fit `Emax` (intended) | Claude, delegated |
| WP3 to WP5 (the three ports) land together with WP6 (interchange) in one integration merge | Claude, delegated |
| CLI tests stay in `Tests/ThreeMDTests` (no new test target), so `Package.swift` is not added to the affected paths | Claude, delegated |
| WP0's human gate is satisfied by the SPEC diff being in the delivery pull request for Leif to read; the merge proceeds under his "Approve and build it" choice and does not wait for a separate SPEC review | Claude, delegated |
| The Rust G1 fallback (remaining measured techniques) applies only if calibration shows under 10% margin; the 0.25 floor is never loosened | Claude, delegated |

Approval of this definition records scope. It is not Leif's review of an implementation diff, an independent human
review, a GitHub approval or a signature, and no lifecycle record may claim one.

## For a session picking this up

- Work happens on branch `leif/structured-binary-2.1` (base `b7ac436`, which is `1ebe67d` plus one commit touching
  only `.specsync/`). The goldens and prototypes were generated from the `1ebe67d` archive; no file they read differs.
- The specification package lives in the lead session's scratch area and is not committed as a whole. Its durable
  copies are: SPEC.md sections 11.3 to 11.5 (WP0), `design.md` in this folder (the full public API), `plan.md` and
  `testing.md` here, the package's test plan and performance gate as
  `docs/design/threemd-2.1/test-plan.md` and `docs/design/threemd-2.1/perf-gate.md`, the fixtures under
  `conformance/structured/` and the input generators under `scripts/bench/` (WP1). Every reference to "test-plan"
  or "perf-gate" sections in this change means those two files.
- Directory ownership and the integration point are in `plan.md`. Lifecycle records (approve, check, review,
  finalize) belong to the lead and name the executing agent.
- Swift code follows the CorvidLabs conventions (explicit access control, no force unwraps, Swift 6 strict
  concurrency, `Sendable` types). TypeScript runs with Bun and `bun test`. Prose is plain English in sentence case.

## From the change's design.md

# Design

The normative format is SPEC.md 1.2, which WP0 brings into the repository:

- [11.1 Version 1 binary envelope](/SPEC.md#111-version-1-binary-envelope) (payload kind table and the
  validation order D1 to D14)
- [11.2 Validation and resource policy](/SPEC.md#112-validation-and-resource-policy)
- [11.3 Structured document payload (kind 2)](/SPEC.md#113-structured-document-payload-kind-2)
- [11.4 Rationale](/SPEC.md#114-rationale-informative) and
  [11.5 Reserved extension points](/SPEC.md#115-reserved-extension-points)
- [12 Self-contained document composition](/SPEC.md#12-self-contained-document-composition) (binary
  envelopes and bundles)

This file summarizes that design and then carries the full public API for Swift, TypeScript and Rust, the error
mapping, `containerInfo`, `encodeTextContainer` and the CLI surface. The API text comes from the specification
package's `api.md`; this archive is where it lives in the repository. Section numbers such as 11.3.9 refer to SPEC.md.
`plan.md` orders the work and `testing.md` maps requirements to tests.

## Summary

Payload kind 2 stores a `Document` as one sequence of length-prefixed records in document order, inside the unchanged
version 1 container. A reader consumes it with one forward cursor: there are no offsets, no index, no string pool and
no padding. Decoding never builds or parses text, except for the rare directive check of Phase Q. Validity is defined
so that kind 2 accepts exactly the documents that canonical text accepts under the same limits, and decodes to the
same value, so a file can always move between text and binary when the target fits `maximumEncodedBytes`.

`DocumentStorageFormat.binary(compression:)` writes kind 2. The 2.0 kind-1 bytes (canonical text behind the header)
move to a new writer, `encodeTextContainer`, for consumers that still run ThreeMD 2.0. Compositions keep the readable
`3md-composition-1` profile, whose envelope may be stored as kind 2 like any other document. Payload kind 3 (a
structured composition) is reserved.

## Container and payload kinds

The 40-byte header, magic `3mdbin\r\n`, little-endian fields and CRC-32/ISO-HDLC are those of 2.0. Header byte 10 is
the payload kind, and the decoded length at offset 28 is the exact uncompressed payload byte count.

| Kind | Payload | Since | Accepted by |
|---|---|---|---|
| 1 | Canonical UTF-8 3md text (readers keep tolerating non-canonical text, as in 2.0) | SPEC 1.1, ThreeMD 2.0 | storage decode; composition decode as a profile envelope |
| 2 | Structured document (11.3) | SPEC 1.2, ThreeMD 2.1 | storage decode; composition decode as a profile envelope |
| 3 | Reserved for a structured composition (11.5) | not defined | nothing: `unsupportedPayloadKind(3)` |
| 0, 4 to 255 | Reserved | not defined | nothing: `unsupportedPayloadKind(k)` |

A decoder checks a binary input in this order; the first failing check decides the error:

| Step | Check | Error |
|---|---|---|
| D1 | Invalid limits; cancellation on entry, in each port's 2.0 order | `invalidLimits` |
| D2 | Input longer than `maximumEncodedBytes` | `oversizedInput` |
| D3 | No 8-byte magic: decode as text (11.2), unchanged | none |
| D4 | Fewer than 40 bytes | `invalidContainer` |
| D5 | Container version not 1 | `unsupportedVersion(v)` |
| D6 | Payload kind not 1 or 2 | `unsupportedPayloadKind(k)` |
| D7 | Compression not 0 or 1 | `unsupportedCompression(c)` |
| D8 | Flags not 0 | `unsupportedFlags(f)` |
| D9 | Reserved field not 0 | `nonzeroReserved` |
| D10 | Decoded length over the kind's bound: `Dmax` for kind 1; `min(Emax − 40, 2 × Dmax)` for kind 2 | `oversizedOutput` |
| D11 | Zero lengths, encoded length not input length − 40, or uncompressed lengths that differ | `lengthMismatch` |
| D12 | CRC mismatch | `checksumMismatch` |
| D13 | LZFSE: no backend, a stream that does not end exactly once or does not produce the declared length, a stream the backend cannot process | `compressionUnavailable(lzfse)`, `lengthMismatch`, `compressionFailed` |
| D14 | Kind 1: bounded text decode (11.2). Kind 2: structured decode (11.3.8) | as stated there |

D2 to D13 are the 2.0 sequence with D6 widened and D10 chosen by kind, so a 2.0 reader stops at D6 with
`unsupportedPayloadKind(2)` before it computes the CRC. The kind-2 bound in D10 never rejects a valid file: every part
of the payload is at most twice the canonical text it stands for, so a payload that passes L4 (`T ≤ Dmax`) has
`n < 2 × T ≤ 2 × Dmax`. Because the bound also applies to LZFSE input, a lowered `maximumDecodedBytes` bounds
decompression, and the uncompressed container must fit `Emax` whether or not it is compressed.

## Payload encoding

Terms: `P[0 ..< n]` is the uncompressed payload; the cursor only moves forward; *remaining* is `n − cursor`, measured
after every byte of the field read so far, including its own length prefix. R, Dmax, Lmax, Pmax and Emax are
`maximumRecordBytes`, `maximumDecodedBytes`, `maximumLines`, `maximumPlanes` and `maximumEncodedBytes`.

**Primitives (11.3.3).**

| Primitive | Encoding | Reader rules |
|---|---|---|
| u8 | one byte | none left: `lengthMismatch` |
| Var | unsigned LEB128, 1 to 4 bytes, 0 to 2^28 − 1, minimal | V1 none left: `lengthMismatch`; V2 a 4th byte with `0x80`: `invalidContainer`; V3 a final `0x00` byte in a multi-byte Var: `invalidContainer` |
| Count(min) | a Var `k` | `k > floor(remaining ÷ min)`: `lengthMismatch`; divide, never multiply; reserve nothing before the check |
| Str(class, limit) | Var length `m`, then `m` UTF-8 bytes stored verbatim | Str1 `m > remaining`: `lengthMismatch`; Str2 `m > limit`: `oversizedRecord`; Str3 ill-formed UTF-8 (each Str on its own): `invalidUTF8`; Str4 a scalar holding LF or CR, or a segment failing 11.3.6.4: `invalidDocument` |
| Number(form) | form 0 absent (x and y only); form 1 zigzag Var integer in `−2^27 ..< 2^27`; form 2 binary32 widened exactly; form 3 binary64 | form 0 for z: `invalidContainer`; truncated: `lengthMismatch`; non-finite: `invalidDocument`; a value that fits an earlier form, or −0: `invalidContainer` |
| Flag bytes | defined bits only | any undefined bit: `invalidContainer` |

A writer normalizes −0 to +0 and picks the first form whose condition holds (TypeScript `Number.isInteger` and
`Math.fround`; Swift `rounded(.towardZero)` and `Double(Float(v))`; Rust `trunc()` and `f64::from(v as f32)`).

**DocumentRecord (11.3.5.1).** The payload is exactly one record:

| Step | Field | Encoding | Rule |
|---|---|---|---|
| S1 | documentFlags | u8 | bit 0 title present, bit 1 preamble present; bits 2 to 7: `invalidContainer` |
| S2 | version | Str(scalar, R) | empty: `invalidDocument` |
| S3 | axis | Str(scalar, R) | rule R2 |
| S4 | title | Str(scalar, R), if bit 0 | none |
| S5 | metadataCount M | Count(2) | none |
| S6 | M × (key, value) | Str(scalar, R) each | per entry: key Str rules, key byte order (`invalidContainer`), R3 on the key, value Str rules |
| S6b | | | after the last entry: key equivalence (`invalidDocument`) |
| S7 | preamble | Str(segment, R − 1), if bit 1 | segment rules, role preamble |
| S8 | planeCount P | Count(4) | `P > Pmax`: `tooManyPlanes`; a preamble with `P = 0`: `invalidDocument` |
| S9 | P × PlaneRecord | | cancellation check before each plane |
| S10 | end | | remaining ≠ 0: `lengthMismatch` |

**PlaneRecord (11.3.5.2).**

| Step | Field | Encoding | Rule |
|---|---|---|---|
| P1 | planeFlags | u8 | bits 0 to 1 z form (1 to 3); bits 2 to 3 x form; bits 4 to 5 y form; bit 6 label present; bit 7 or z form 0: `invalidContainer` |
| P2 to P4 | z, x, y | Number(form) | x and y only when their form is not 0 |
| P5 | label | Str(scalar, R), if bit 6 | none |
| P6 | attributeCount A | Count(3) | none |
| P7 | A × (key, value) | Str(scalar, R) each | per entry: key Str rules, key byte order (`invalidContainer`), value Str rules |
| P7a | | | after the last entry: key equivalence (`invalidDocument`) |
| P7b | | | no key holds `"` or `'`: R9 on each key; otherwise the plane is marked for Phase Q |
| P8 | body | Str(segment, R) | segment rules, role body; *final* only for the last plane |

The smallest document is 6 bytes (`00 01 31 00 00 00`) and the smallest plane 4 bytes (`01 00 00 00`).

## Representability (11.3.6)

These rules describe exactly the documents whose 2.0 canonical text parses back to an equal document, which is the set
the 2.1 `validate` accepts once limits are set aside. Every violation is `invalidDocument`, except key order
(`invalidContainer`).

- **W** is the frozen whitespace set of 19 scalars: U+0009, U+0020, U+00A0, U+1680, U+2000 to U+200B, U+202F, U+205F
  and U+3000. Every port trims and tests blank lines with W, never with platform tables.
- **Key order and equivalence.** Keys in a map are in strictly increasing raw UTF-8 byte order (equal to code point
  order, not UTF-16 order). After the last entry, keys with equal NFC forms are rejected. All-ASCII maps need no NFC
  work; a non-ASCII key can normalize to ASCII (U+212A becomes `K`).
- **R2, axis.** Equals the port's own 2.0 normalization of itself (trim W, lowercase), compared byte for byte.
- **R3, metadata key.** No `:`; first and last scalars not in W; first byte not `#`; not `3md`, `axis` or `title`
  under ASCII case folding. The empty key is valid.
- **R9, attribute key (planes without quote characters).** Not empty; no space, tab or `=`; first and last scalars
  not in W; equal to its own 2.0 lowercase mapping; not `z`, `x`, `y` or `label`.
- **Values** need only the scalar rule (no LF or CR).
- **R7** no two planes share a z (L0). **R8** a preamble needs at least one plane (S8).
- **Segments (preamble and bodies), G1 to G6.** An empty preamble is invalid (G1); a trailing CR (G2) or any CRLF
  (G3) is invalid; a blank first or last line is invalid (G4); outside a fence, a line equal to `@plane` or starting
  with `@plane` and a space or tab is invalid, and a fence closes only with three copies of the character that opened
  it (G5); an open fence at the end of the preamble or a non-final body is invalid (G6).
- **Phase Q.** For each marked plane, build its canonical directive line exactly as the 2.0 writer does (attributes
  in the port's 2.0 NFC writer order) and parse it with the port's 2.0 parser, for example inside
  `---\n3md: "1"\naxis: "a"\n---\n\n` + line + `\n`. The plane is representable exactly when the parse returns the
  stored z, x, y, label and byte-equal attributes.

## Canonical text metrics (11.3.7)

The reader computes the canonical text length T and physical line count Lines without building the text. With
`Q(s) = len(s) + 2 + esc(s)` (esc counts `"` and `\`) and `Nn(v)` the byte length of the canonical number spelling:

- `DirLen(p) = 9 + Nn(z) + [7 + Q(label)] + [3 + Nn(x)] + [3 + Nn(y)] + Σ (2 + len(key) + Q(value))`
- `T = 4 + (6 + Q(version)) + (7 + Q(axis)) + [8 + Q(title)] + Σ metadata (3 + len(key) + Q(value)) + 4 +
  [2 + len(preamble)] + Σ planes (2 + DirLen(p) + [len(body) + 1 if the body is not empty])`
- `Lines = 5 + [1 if title] + M + [2 + LF(preamble)] + Σ planes (2 + [1 + LF(body) if the body is not empty])`

A form-2 or form-3 number needs formatting only when the bound `1 ≤ Nn ≤ 24` cannot decide a check.

## Decoding (11.3.8)

The decoder runs Phase S, then Phase L, then Phase Q, and reports the first failing check in that order.

- **Phase S** runs S1 to S10 and P1 to P8, enforces the per-string limits and Pmax, and accumulates lengths, escape
  counts, LF counts and the non-integer numbers.
- **Phase L:** L0 duplicate z (`invalidDocument`); L1 `R < 3` (`oversizedRecord`); L2 a frontmatter line over R
  (`oversizedRecord`); L3 a directive line over R (`oversizedRecord`); L4 `T > Dmax` (`oversizedOutput`); L5
  `Lines > Lmax` (`tooManyLines`).
- **Phase Q** runs for each marked plane, with a cancellation check before and after each parse.

Phase S work is linear and its allocation is a constant factor of `n`, which D10 bounds by `2 × Dmax`. Phase Q runs
only after L3 and L4 bound every directive by R and the whole text by Dmax. Implementations should not build result
maps before Phase L passes; a validate-then-materialize reader conforms. The result is Swift
`Document(version:axis:title:metadata:preamble:planes:)`, the TypeScript plain-object shape of the 2.0 bounded decoder,
or a Rust `Document` with `BTreeMap` maps.

## Writing (11.3.9)

| Step | Action | Error |
|---|---|---|
| W1 | Validate limits and check cancellation, in the port's 2.0 order | `invalidLimits` |
| W1b | `Emax < 40` | `oversizedInput` |
| W2 | Normalize as the port's 2.0 text writer does: −0 to +0; keys in raw UTF-8 byte order; TypeScript merges equivalent keys (first spelling, last value) after running the 2.0 `validateRecords` on the unmerged input and rejects lone surrogates; Rust rejects equivalent keys | as stated |
| W3 | Emit the fields into a buffer capped at `Emax − 40` payload bytes, checked before each append | `oversizedInput` |
| W4 | Self-check: run the reader's Phases S, L and Q over the emitted payload with the same routine decode uses (it may skip building values and re-validating UTF-8 the writer produced from native strings) | the reader's codes |
| W5 | Compression: LZFSE without a backend `compressionUnavailable(lzfse)`; an unknown identifier (TypeScript) `unsupportedCompression`; LZFSE output capped at `Emax − 40` | as stated |
| W6 | Write the header (version 1, kind 2, flags 0, reserved 0, lengths, CRC) and the payload; check cancellation | none |

W2 never rejects non-finite coordinates, duplicate z or unrepresentable fields; W3 emits them (±∞ as form 2, NaN as
form 3) and W4 rejects them. Accept or reject always equals the 2.1 `validate`, except that kind 2 requires the file to
fit `Emax` and never compares T with `Emax`; for an invalid document the error code follows the structured precedence
and can differ from `.text`. Determinism: exact fields and flags, minimal Vars, canonical number forms, keys in byte
order with their spelling kept, values and planes verbatim, no normalization; LZFSE bytes are outside byte identity.

## Limits, errors, cancellation and Unicode

**Limits (11.3.11).** `DocumentDecodeLimits` is unchanged:

| Limit | Text and kind 1 | Kind 2 |
|---|---|---|
| `maximumEncodedBytes` | input bytes | the input, and the uncompressed container (`40 + n ≤ Emax`); never compared with T |
| `maximumDecodedBytes` | decompressed text bytes | T (L4); also `n ≤ 2 × Dmax` at D10 |
| `maximumLines` | physical lines | Lines (L5) |
| `maximumPlanes` | planes | planeCount (S8, before L5) |
| `maximumRecordBytes` | each line, scalar, preamble and body | each scalar ≤ R, preamble ≤ R − 1, body ≤ R; frontmatter and directive lines ≤ R; R ≥ 3 |

A kind-2 file can be accepted under an `Emax` that its canonical text would exceed (80 empty planes: a small file with
`T = 1056` decodes under `Emax = 1000`); saving it as text under the same limits then fails with `oversizedInput`.

**Errors (11.3.12).** No code is added:

| Condition | Code |
|---|---|
| Truncated field; Var or Str past remaining; count framing; trailing bytes; container lengths | `lengthMismatch` |
| 4th Var byte with `0x80`; non-minimal Var; undefined flag bit; z form 0; non-canonical number form or −0; keys out of byte order or identical | `invalidContainer` |
| Ill-formed UTF-8 | `invalidUTF8` |
| A string over R or a preamble over R − 1; `R < 3`; a frontmatter or directive line over R | `oversizedRecord` |
| Kind-2 decoded length over `min(Emax − 40, 2 × Dmax)`; `T > Dmax` | `oversizedOutput` |
| `Lines > Lmax` | `tooManyLines` |
| `planeCount > Pmax` | `tooManyPlanes` |
| A file over Emax; a writer payload over `Emax − 40`; `Emax < 40` on write | `oversizedInput` |
| Non-finite coordinate, duplicate z, scalar line break, empty version, R2, R3, R9, segment rules, preamble without planes, Phase Q failure, equivalent keys, TypeScript lone surrogate | `invalidDocument(detail)` |
| Payload kind 0 or 3 to 255 | `unsupportedPayloadKind(k)` |
| Cancellation | Swift `CancellationError`, the TypeScript AbortSignal reason, Rust `Cancelled` |

**Cancellation (11.3.13).** Checked on entry, during the CRC at least every 65,536 bytes and after it, before each
plane during decoding and emission, within every hand-written byte scan and within UTF-8 validation of strings over
65,536 bytes at least every 65,536 bytes, before and after each Phase Q parse, and before returning. Long strings are
validated in chunks split at scalar boundaries, each chunk validated as a complete string; TypeScript uses one shared
fatal `TextDecoder` with non-streaming calls only. A cancelled or failed call returns no document and no bytes.

**Unicode (11.3.15).** Kind-2 bytes never depend on Unicode data: keys are in byte order and strings are verbatim.
Acceptance uses Unicode data where 2.0 text validation does (NFC equivalence, lowercase mappings, Phase Q). The ports
agree on every input whose strings hold only Unicode 13.0 assigned code points, on the pinned CI toolchains (Swift
6.3.3, Node 24, Bun 1.4.2, Rust 1.95 with `unicode-normalization` 0.1.25). The assigned set is committed as
`scripts/structured/unicode-13.0-assigned.json`. ThreeMD declares no runtime minimum; older runtimes are outside the
guarantee.

## Worked example

SPEC 11.3.17 example 1: a 144-byte canonical text with title `Week`, metadata `owner: "ops"`, a plane `z=0
label="Mon"` with body `# Standup`, and a plane `z=1.5 label="Tue" x=-2 kind="note"` with body `Ship it`. Its kind-2
file is 113 bytes with CRC-32 `0x8A5B3B70`:

```
offset  bytes                                            meaning
0       33 6d 64 62 69 6e 0d 0a 01 00 02 00 00 00 00 00  magic, version 1, kind 2, compression 0, flags 0
16      00 00 00 00 49 00 00 00 00 00 00 00              reserved 0, encoded length 73
28      49 00 00 00 00 00 00 00 70 3b 5b 8a              decoded length 73, CRC 0x8A5B3B70
40      01 03 31 2e 30 04 74 69 6d 65 04 57 65 65 6b     flags (title), "1.0", "time", "Week"
55      01 05 6f 77 6e 65 72 03 6f 70 73                 1 metadata entry: "owner" = "ops"
66      02                                               2 planes
67      41 00 03 4d 6f 6e 00 09 23 20 53 74 61 6e 64 75 70
                                                         z form 1, label; z 0; "Mon"; 0 attributes; "# Standup"
84      46 00 00 c0 3f 03 03 54 75 65 01 04 6b 69 6e 64 04 6e 6f 74 65 07 53 68 69 70 20 69 74
                                                         z form 2, x form 1, label; z 1.5; x -2; "Tue";
                                                         1 attribute "kind" = "note"; "Ship it"
```

A 2.0 reader stops at offset 10 with `unsupportedPayloadKind(2)`.

---

## Public API

### Principles

- **Additive.** No public enum gains a case and no existing signature changes. `DocumentStorageFormat`,
  `DocumentCompression`, `DocumentStorageError`, `DocumentDecodeLimits`, the composition types and their error enums
  stay exactly as they are, so exhaustive `switch` and `match` statements compiled against 2.0 keep compiling.
- **One behavior change.** `encode(_, format: .binary(compression:))` writes payload kind 2. The 2.0 kind-1 bytes
  move to `encodeTextContainer`.
- **No lazy or partial-access API.** The only inspection API reads the 40-byte header (`containerInfo`).
- **No payload kind 3.** Kind 3 is reserved (11.5). No constant names it, and every reader reports
  `unsupportedPayloadKind(3)`.
- **The usual rules hold.** Calls are synchronous, pure and bounded; they check cancellation and return no partial
  result; they do no file or network I/O. There is no new runtime dependency (Rust keeps
  `unicode-normalization = "=0.1.25"` only, and adds `#![forbid(unsafe_code)]`).
- **No new error codes** (11.3.12).

### Existing entry points in 2.1

| Entry point | 2.1 behavior |
|---|---|
| `DocumentStorageCodec.encode(doc, format: .binary(c), limits)` | Writes **payload kind 2** (11.3.9). Same parameters and error type. The accept or reject decision equals `.text` and the 2.1 `validate` (11.3.1), except that kind 2 requires the file (not the canonical text) to fit `maximumEncodedBytes`. For an invalid document the error code follows the structured precedence, which can differ from `.text`. |
| `DocumentStorageCodec.encode(doc, format: .text, limits)` | Unchanged. |
| `DocumentStorageCodec.decode(data, limits)` | Accepts text, kind 1 and **kind 2**. Kinds 0 and 3 to 255 report `unsupportedPayloadKind(k)`. |
| `DocumentStorageCodec.validate(doc, limits)` | Same signature and error type. Two bug fixes only (11.3.1): Rust spells the 92 affected powers of two correctly, so it now accepts them; Swift trims with the frozen whitespace set W instead of `CharacterSet.whitespaces`. TypeScript is unchanged. |
| `DocumentStorageCodec.isBinary(data)` | Unchanged (magic only). |
| `DocumentCompositionCodec.encode(c, limits, documentLimits)` | Unchanged: readable profile text. |
| `DocumentCompositionCodec.document(for:)` | Unchanged. Encoding its result with `.binary` now yields a kind-2 envelope. |
| `DocumentCompositionCodec.decode(data, limits, documentLimits)` | Accepts text and kind-1 and **kind-2** envelopes, through storage decode with the profile limits (12.2). Kind 3 reports `unsupportedPayloadKind(3)`. No code change is needed beyond storage decode. |
| `DocumentFileComposition.resolve(...)` | Accepts supplied children that are text or payload kind 1 or 2. A kind-3 child is refused with `unsupportedPayloadKind(3)`. No code change is needed beyond storage decode. |
| Rust `storage::canonical_number` / `swift_double` (crate-private) | Fixed to emit the shortest round-trip spelling (11.3.7); text output changes only for the 92 powers of two that did not round-trip in 2.0. |

### Swift (`Sources/ThreeMD`)

New public declarations:

```swift
// MARK: - DocumentStorage.swift

/// A payload kind in the version 1 general binary container (header byte 10).
///
/// A struct rather than an enum, so future kinds are additive and never break an exhaustive `switch`.
public struct DocumentPayloadKind: RawRepresentable, Hashable, Sendable, CustomStringConvertible {
    /// The header byte at offset 10.
    public let rawValue: UInt8

    /// Creates a kind from its header byte. Every value is representable, including reserved ones.
    /// - Parameter rawValue: The header byte.
    public init(rawValue: UInt8)

    /// Canonical UTF-8 3md text behind the binary header (ThreeMD 2.0, SPEC 11.1).
    public static let canonicalText: DocumentPayloadKind
    /// Structured document records (ThreeMD 2.1, SPEC 11.3).
    public static let structuredDocument: DocumentPayloadKind

    /// `canonicalText`, `structuredDocument`, or `reserved(N)`.
    public var description: String { get }
}

/// The raw fixed header fields of a binary container, reported without validating them, the payload or the checksum.
public struct DocumentContainerInfo: Hashable, Sendable {
    /// The independent container version; 1 for every payload kind in ThreeMD 2.1.
    public let containerVersion: UInt16
    /// The payload kind byte.
    public let payloadKind: DocumentPayloadKind
    /// The raw compression identifier; compare it with `DocumentCompression.rawValue`.
    public let compression: UInt8
    /// The raw feature flags.
    public let flags: UInt32
    /// The raw reserved field.
    public let reserved: UInt32
    /// The declared encoded payload byte count.
    public let encodedPayloadByteCount: UInt64
    /// The declared decoded (uncompressed) payload byte count.
    public let decodedPayloadByteCount: UInt64
    /// The declared CRC-32/ISO-HDLC value.
    public let checksum: UInt32
}

// MARK: - DocumentStorageCodec.swift

extension DocumentStorageCodec {
    /// The payload kinds this release decodes: `canonicalText` and `structuredDocument`.
    public static let supportedPayloadKinds: Set<DocumentPayloadKind>

    /// Reads the 40-byte header without validating it, the payload or the checksum.
    /// - Parameter data: Complete or partial input; at most the first 40 bytes are read.
    /// - Returns: `nil` when the input does not begin with the binary magic (`isBinary` is false).
    /// - Throws: `DocumentStorageError.invalidContainer` when the magic is present but fewer than 40 bytes exist.
    public static func containerInfo(_ data: Data) throws -> DocumentContainerInfo?

    /// Writes payload kind 1, canonical text behind the binary header, byte-identical to ThreeMD 2.0 `.binary`.
    ///
    /// Use this only for files that ThreeMD 2.0.x must read. `encode(_:format:limits:)` with `.binary` writes the
    /// structured payload, which is smaller and decodes several times faster.
    /// - Parameters:
    ///   - document: The document to store.
    ///   - compression: `.none`, or `.lzfse` where the Compression framework exists.
    ///   - limits: The storage policy, applied exactly as the 2.0 binary writer applied it.
    /// - Returns: The complete container.
    /// - Throws: `DocumentStorageError` exactly as the 2.0 binary writer did, or `CancellationError` where supported.
    public static func encodeTextContainer(
        _ document: Document,
        compression: DocumentCompression = .none,
        limits: DocumentDecodeLimits = .standard
    ) throws -> Data
}
```

Changed behavior and documentation:

- `encode(_:format:limits:)` with `.binary(compression:)` writes payload kind 2. Doc comment: "Produces canonical
  readable text, or the version 1 binary container with a structured document payload (payload kind 2). Use
  `encodeTextContainer(_:compression:limits:)` for files that ThreeMD 2.0 must read."
- `decode(_:limits:)` accepts payload kind 2. Doc comment adds: "Payload kinds 1 and 2 are accepted; other kinds
  throw `unsupportedPayloadKind`."
- `DocumentStorageFormat` doc comment: "Text remains the portable interchange format. `.binary` writes the structured
  document payload (SPEC 11.3)." Case `.binary(compression:)`: "The version 1 container with a structured document
  payload and the selected compression identifier."
- `DocumentStorageCodec` type comment: payload kind "1 = canonical UTF-8 3md, 2 = structured document".
- `DocumentStorageError` documentation and descriptions (text only, no new case):
  - `.invalidContainer`: comment "A recognized binary container has an invalid header or structured payload
    encoding."; description "The binary container or its structured payload encoding is invalid."
  - `.unsupportedPayloadKind(k)`: comment "The header declares a payload kind this operation does not accept.";
    description "Unsupported 3md binary payload kind \(k) for this operation."

Internal (not public):

- `DocumentStorageStructured.swift` (new): `StructuredReader` (Phases S, L and Q over `UnsafeRawBufferPointer` with
  `loadUnaligned`), `StructuredWriter`, the segment scan (`memchr` for LF), the metrics of 11.3.7.
- UTF-8 validity uses `String(decoding:as: UTF8.self)` followed by a byte comparison of the result's `utf8` with the
  input (`withUTF8` and `memcmp`), in chunks of at most 65,536 bytes for long strings (11.3.13). There is no
  hand-written validator. The writer's self-check skips UTF-8 validation of bytes it produced from Swift strings.
- Key order uses `utf8.lexicographicallyPrecedes`; key equivalence uses `Set<String>` insertion (11.3.6.1). Every
  byte-exact comparison (axis normalization, Phase Q results) compares `utf8`.
- `DocumentStorageChecksum`: slicing-by-8 tables over `UnsafeRawBufferPointer`, used by kinds 1 and 2. The 2.0
  decode copies `Data(data.dropFirst(40))` and `Data(data.prefix(36))` are removed. The internal entry
  `checksum(header:payload:)` keeps its signature for the existing tests.
- `ThreeMDWhitespace` (new, internal): the frozen set W of 11.3.6 and a scalar-wise trim. It replaces
  `trimmingCharacters(in: .whitespaces)` in `Parser.swift`, `Axis.swift`, `DocumentStorageValidation.swift` and
  `Serializer.swift`, so Swift text validation no longer depends on the platform's `CharacterSet.whitespaces` (on
  Darwin the two sets are equal; on non-Darwin Foundation builds they can differ at U+200B). `MarkdownRenderer.swift`
  is presentation and keeps its current calls.
- `DocumentStorageCompression`: the LZFSE transcoder is reused for kind 2 with the D10 bound as the decoded cap.

Concurrency: the new types are `Sendable`. Cancellation goes through the existing `DocumentStorageCancellation.check()`
(`CancellationError`; a no-op on runtimes without Swift concurrency).

### TypeScript (`js/src`)

Export surface: `js/src/index.ts` re-exports from `./storage.js`, adding two names to the existing list:

```ts
export {
  DocumentCompression, DocumentDecodeLimits, DocumentPayloadKind, DocumentStorageCodec, DocumentStorageError,
  DocumentStorageFormat, type DocumentContainerInfo, type DocumentStorageErrorCode,
} from "./storage.js";
```

Nothing else is exported. The new module `js/src/structured.ts` (reader, writer, metrics, segment rules, Phase Q) and
`js/src/checksum.ts` (slicing CRC shared by kinds 1 and 2) are internal.

New declarations (`js/src/storage.ts`):

```ts
/** Payload kinds in the version 1 general binary container. Plain constants, so new kinds are additive. */
export const DocumentPayloadKind: Readonly<{ canonicalText: 1; structuredDocument: 2 }>;
// Implemented as: /* @__PURE__ */ Object.freeze({ canonicalText: 1, structuredDocument: 2 } as const)
export type DocumentPayloadKind = number;

/** Raw header fields, reported without validation. Lengths are bigint because the header stores u64 values. */
export interface DocumentContainerInfo {
  readonly containerVersion: number;
  readonly payloadKind: number;
  readonly compression: number;
  readonly flags: number;
  readonly reserved: number;
  readonly encodedPayloadByteCount: bigint;
  readonly decodedPayloadByteCount: bigint;
  readonly checksum: number;
}

export class DocumentStorageCodec {
  // Existing members keep their signatures.
  // encode(document, DocumentStorageFormat.binary(c), limits, signal) now writes payload kind 2.
  // decode(data, limits, signal) now accepts payload kind 2.

  /** The payload kinds this release decodes, [1, 2]. Frozen. */
  public static readonly supportedPayloadKinds: readonly number[]; // /* @__PURE__ */ Object.freeze([1, 2])

  /**
   * Header-only inspection; at most the first 40 bytes are read.
   * @returns null when the input does not begin with the binary magic.
   * @throws DocumentStorageError("invalidContainer") when the magic is present but fewer than 40 bytes exist.
   */
  public static containerInfo(data: Uint8Array): DocumentContainerInfo | null;

  /**
   * Payload kind 1, byte-identical to the ThreeMD 2.0 `.binary` output, for files that ThreeMD 2.0.x must read.
   * @throws DocumentStorageError exactly as the 2.0 binary writer did, or the AbortSignal reason.
   */
  public static encodeTextContainer(
    document: Document,
    compression?: DocumentCompression,
    limits?: DocumentDecodeLimits,
    signal?: AbortSignal,
  ): Uint8Array;
}
```

The `DocumentStorageErrorCode` union and the `DocumentStorageError` class are unchanged.

Observable behavior:

- **Decoded values** (11.3.8): plain objects `{ version, axis, title, metadata, preamble, planes }` and planes
  `{ z, label, x, y, attributes, body }`, properties created in that order; `null` for absent values; metadata and
  attributes created with `Object.create(null)` and filled in stored order (raw UTF-8 byte order); nothing frozen.
  JavaScript enumerates integer-like keys first whatever the insertion order, so tests compare with `documentsEqual`
  or `toEqual`, never with key enumeration order.
- **Lone surrogates.** The writer rejects a string holding a lone surrogate with `invalidDocument("Strings must
  contain losslessly representable Unicode scalar values.")`, using the existing `utf8Length` scan (which also runs
  where `String.prototype.isWellFormed` is missing).
- **Equivalent keys.** The writer merges canonically equivalent keys (first spelling, last value), exactly as
  `canonicalStrings`. When a map actually contains equivalent keys, it first runs the existing `validateRecords` on
  the unmerged document, so lone surrogates and record limits in a dropped value still fail as in 2.0 `validate`.
  Without this, the prototype measured 4 disagreements in 400,000 fuzz cases.
- **Key order.** The writer sorts by code point (equal to UTF-8 byte order), never with `<`.
- **UTF-8.** One lazily created `TextDecoder("utf-8", { fatal: true, ignoreBOM: true })`, called only without the
  `stream` option, so it never holds pending bytes. A string longer than 65,536 bytes is split at scalar boundaries
  (step back over at most 3 continuation bytes, 11.3.13) into chunks of at most 65,536 bytes; each chunk, including
  the last, is decoded by a separate non-streaming call, with a cancellation check between chunks. The streaming
  variant that 11.3.13 also allows (all chunks but the last with `{ stream: true }`, the last with
  `{ stream: false }`) needs a new decoder for every chunked string and after every decode error; the shared-decoder
  design avoids that. Decoding the last chunk with `{ stream: true }` is a defect: a string ending in `E2 82` is then
  accepted and its pending bytes join the next string.
- **Header lengths** are read with `getBigUint64`. A caller buffer is copied or read once, so overwriting it after
  decode does not change the result.

Keeping the element bundle unaffected. `element/src/three-md.ts` imports only `parse` from `js/src/index.ts`, but
`index.ts` imports `canonicalNumber` from `storage.ts` and re-exports the storage classes, so `storage.ts` and
everything it imports are in the element's module graph. Bun removes them only when every module-level statement is
free of side effects. The 2.0 bundle (48,816 bytes) contains no storage code, and that must stay true:

1. `storage.ts`, `structured.ts` and `checksum.ts` have no top-level side effects. Every module-level initializer is a
   literal, a function or class declaration, or an expression marked `/* @__PURE__ */`. CRC tables, the
   `TextDecoder`, `TextEncoder`, `DataView` scratch buffers and typed arrays are created lazily on first use (a
   module-level `let table: Int32Array | null = null` plus an accessor) or annotated pure. No top-level IIFE, no
   top-level `new` without the annotation.
2. `canonicalNumber` moves to a new pure module `js/src/number.ts`, imported by both `index.ts` and `storage.ts` and
   re-exported from `storage.ts` for compatibility. The parser then has no import edge into `storage.ts`.
3. `scripts/check-element-bundle.mjs` gains two assertions on the freshly built bundle: it contains none of the
   markers `TextDecoder`, `Int32Array`, `Float32Array`, `DocumentStorageError`, `Scalar fields cannot contain`,
   `structured payload`, `getBigUint64`; and its size is at most 50,000 bytes. The existing drift check (fresh build
   equals `web/assets/three-md.js` and `element/dist/three-md.js`) stays.

### Rust (`rust/src`)

New public items (`storage.rs`, re-exported from `lib.rs`):

```rust
/// Payload kind 1: canonical UTF-8 text behind the binary header (ThreeMD 2.0, SPEC 11.1).
pub const PAYLOAD_KIND_CANONICAL_TEXT: u8 = 1;
/// Payload kind 2: structured document records (ThreeMD 2.1, SPEC 11.3).
pub const PAYLOAD_KIND_STRUCTURED_DOCUMENT: u8 = 2;
/// The payload kinds this release decodes.
pub const SUPPORTED_PAYLOAD_KINDS: [u8; 2] = [1, 2];

/// Raw fixed header fields of a binary container, reported without validation.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
#[non_exhaustive]
pub struct DocumentContainerInfo {
    /// The independent container version; 1 for every payload kind in ThreeMD 2.1.
    pub container_version: u16,
    /// The payload kind byte.
    pub payload_kind: u8,
    /// The raw compression identifier.
    pub compression: u8,
    /// The raw feature flags.
    pub flags: u32,
    /// The raw reserved field.
    pub reserved: u32,
    /// The declared encoded payload byte count.
    pub encoded_payload_byte_count: u64,
    /// The declared decoded (uncompressed) payload byte count.
    pub decoded_payload_byte_count: u64,
    /// The declared CRC-32/ISO-HDLC value.
    pub checksum: u32,
}

/// Reads the 40-byte header without validating it, the payload or the checksum.
///
/// Returns `Ok(None)` when the input does not begin with the binary magic, and `Err(InvalidContainer)` when the magic
/// is present but fewer than 40 bytes exist.
pub fn container_info(data: &[u8]) -> Result<Option<DocumentContainerInfo>, DocumentStorageError>;

/// Writes payload kind 1, byte-identical to ThreeMD 2.0 `encode(.., Binary(c), ..)`, for files that ThreeMD 2.0.x must
/// read. Errors are exactly those of the 2.0 binary writer.
pub fn encode_text_container(
    document: &Document,
    compression: DocumentCompression,
    limits: &DocumentDecodeLimits,
    options: &OperationOptions,
) -> Result<Vec<u8>, DocumentStorageError>;
```

`lib.rs` adds `DocumentContainerInfo`, `PAYLOAD_KIND_CANONICAL_TEXT`, `PAYLOAD_KIND_STRUCTURED_DOCUMENT` and
`SUPPORTED_PAYLOAD_KINDS` to its `pub use storage::{...}` list.

Changed behavior:

- `storage::encode(document, DocumentStorageFormat::Binary(c), limits, options)` writes payload kind 2.
- `storage::decode` accepts payload kind 2.
- `canonical_number` and `swift_double` take the shortest digits from `{:e}` or `{:?}` and use the explicitly rounded
  spelling with the same digit count only when it parses back to the same value (ties go to the even neighbour, as in
  Swift and JavaScript). The prototype matched TypeScript on 1,003,863 values (every signed power of two, 10^k for k
  in −30 to 30, boundaries and 1,000,000 random bit patterns); the 2.0 code mismatched on 92.

Internal:

- New private module `structured.rs`: cursor, number forms, `str::from_utf8` per string (chunked above 65,536 bytes),
  a SWAR LF scan, segment rules, byte-order key checks, equivalence through `unicode-normalization`, R2, R3 and R9,
  Phase L with the bound shortcut, Phase Q through `crate::parse`, `read_document(.., materialize)` and the writer.
- New private module `checksum.rs`: `const` slicing tables. Slicing-by-16 is recommended (measured 2.98 GB/s against
  1.89 GB/s for slicing-by-8 on the reference machine) and keeps the kind-1 decode within the 1.10 gate. No
  `std::arch` path; `#![forbid(unsafe_code)]` in `lib.rs`.
- z uniqueness: a `HashSet<u64>` of bit patterns. All cap arithmetic uses `checked_sub` or the W1b guard, so 32-bit
  targets (`i686-unknown-linux-gnu` in CI) cannot overflow.

### Error mapping

No code is added (11.3.12). Each entry point raises:

| Entry point | Error type | Kind-2 codes |
|---|---|---|
| Storage decode | Swift `DocumentStorageError`; TypeScript `DocumentStorageError`; Rust `DocumentStorageError` | every code of 11.3.12, plus cancellation |
| Storage encode `.binary` | same | `invalidLimits`, `oversizedInput` (W1b, W3, W5), the reader's codes from W4, `compressionUnavailable`, `unsupportedCompression` (TypeScript), cancellation |
| `encodeTextContainer` | same | exactly the 2.0 `.binary` codes |
| `containerInfo` | same | `invalidContainer` only |
| Composition decode | Swift and TypeScript: `DocumentCompositionError` for `profileBytesExceeded` and profile and graph codes, `DocumentStorageError` for other storage codes. Rust: `DocumentCompositionError`, storage codes wrapped as `Storage(code)` | as 2.0; `oversizedInput`, `oversizedOutput` and `oversizedRecord` from the envelope become `profileBytesExceeded`; `unsupportedPayloadKind(3)` for kind 3 |
| File resolver | as 2.0 | children of kind 1 and 2 accepted; kind 3 refused with `unsupportedPayloadKind(3)` |

Cancellation stays Swift `CancellationError`, the TypeScript `AbortSignal` reason and Rust
`DocumentStorageError::Cancelled`. Inside composition decode a binary envelope is decoded with `maximumEncodedBytes`,
`maximumDecodedBytes` and `maximumRecordBytes` equal to `maximumProfileBytes` and `maximumPlanes` equal to 1, so the
kind-2 decoded-length bound is `maximumProfileBytes − 40`.

### `containerInfo` per language

| Field | Swift | TypeScript | Rust |
|---|---|---|---|
| container version | `containerVersion: UInt16` | `containerVersion: number` | `container_version: u16` |
| payload kind | `payloadKind: DocumentPayloadKind` | `payloadKind: number` | `payload_kind: u8` |
| compression | `compression: UInt8` | `compression: number` | `compression: u8` |
| flags | `flags: UInt32` | `flags: number` | `flags: u32` |
| reserved | `reserved: UInt32` | `reserved: number` | `reserved: u32` |
| encoded length | `encodedPayloadByteCount: UInt64` | `encodedPayloadByteCount: bigint` | `encoded_payload_byte_count: u64` |
| decoded length | `decodedPayloadByteCount: UInt64` | `decodedPayloadByteCount: bigint` | `decoded_payload_byte_count: u64` |
| checksum | `checksum: UInt32` | `checksum: number` | `checksum: u32` |
| no magic | returns `nil` | returns `null` | `Ok(None)` |
| magic, fewer than 40 bytes | throws `invalidContainer` | throws `invalidContainer` | `Err(InvalidContainer)` |

### Text-container writer per language

| Language | Name |
|---|---|
| Swift | `DocumentStorageCodec.encodeTextContainer(_:compression:limits:)` |
| TypeScript | `DocumentStorageCodec.encodeTextContainer(document, compression?, limits?, signal?)` |
| Rust | `storage::encode_text_container(document, compression, limits, options)` |

`encodeTextContainer` is the 2.0 binary writer, unchanged, including its validation and error order.

### Migration snippets

```swift
// 2.0 and 2.1: same call. In 2.1 the result is payload kind 2.
let bytes = try DocumentStorageCodec.encode(document, format: .binary(compression: .none))
// For a ThreeMD 2.0.x reader, write payload kind 1 instead:
let legacy = try DocumentStorageCodec.encodeTextContainer(document)
// Which kind is this file?
if let info = try DocumentStorageCodec.containerInfo(bytes),
    !DocumentStorageCodec.supportedPayloadKinds.contains(info.payloadKind) {
    // needs a newer ThreeMD
}
// A binary composition bundle is the profile envelope stored as kind 2:
let bundle = try DocumentStorageCodec.encode(
    DocumentCompositionCodec.document(for: composition), format: .binary(compression: .none))
let reopened = try DocumentCompositionCodec.decode(bundle)
```

```ts
const bytes = DocumentStorageCodec.encode(document, DocumentStorageFormat.binary());   // payload kind 2
const legacy = DocumentStorageCodec.encodeTextContainer(document);                      // payload kind 1
const kind = DocumentStorageCodec.containerInfo(bytes)?.payloadKind;                    // 2
```

```rust
let bytes = storage::encode(&document, DocumentStorageFormat::Binary(DocumentCompression::None), &limits, &options)?;
let legacy = storage::encode_text_container(&document, DocumentCompression::None, &limits, &options)?;
let kind = storage::container_info(&bytes)?.map(|info| info.payload_kind); // Some(2)
```

To convert a 2.0 `.3mdb` (kind 1) to kind 2, decode it and encode it with `.binary`; the `Document` is identical.
Converting back with `encodeTextContainer` reproduces the 2.0 bytes exactly. A ThreeMD 2.0.x application that opens a
2.1 file sees `DocumentStorageError.unsupportedPayloadKind(2)` (Rust composition decode:
`DocumentCompositionError::Storage(UnsupportedPayloadKind(2))`) and should present it as "this file needs a newer
ThreeMD".

## CLI surface (`Sources/CLI/main.swift`, product `threemd`)

The CLI is not a library API, but its surface is part of the `ThreeMDCLI` contract:

- Every subcommand (`validate`, `info`, `html`, `links`, `check-links`) reads its input as bytes, from a path or from
  standard input (`-`). Input with the binary magic goes through `DocumentStorageCodec.decode` with standard limits;
  other input keeps the 2.0 path (UTF-8 decode and `Parser().parse`) and its output, byte for byte.
- **Storage failures.** A storage failure prints one line, `threemd: <path>: <code>: <description>`, to stderr
  (`<path>` is `-` for standard input) and exits 1. With `--json`, stdout carries the existing failure shape
  `{"ok": false, "error": {"code", "message", "line", "detail"}}` (the existing `ErrorOutput`), filled for a
  `DocumentStorageError` as follows:
  - `code`: the storage case name, the same strings as the TypeScript `DocumentStorageErrorCode` (for example
    `checksumMismatch`, `unsupportedPayloadKind`, `invalidText`). Today's `ErrorOutput` reports `"error"` for
    anything that is not a `ParseError`; 2.1 adds the storage branch.
  - `message`: the error's `localizedDescription`.
  - `detail`: the associated value as a string: the decimal number for `unsupportedVersion(v)`,
    `unsupportedPayloadKind(k)`, `unsupportedCompression(c)` and `unsupportedFlags(f)`; the decimal raw value for
    `compressionUnavailable(c)`; the detail text for `invalidDocument(detail)`; the inner `ParseError` code for
    `invalidText(error)`. Other cases have no detail.
  - `line`: the inner `ParseError` line for `invalidText`; other cases have no line.
  - Absent `detail` and `line` keep today's `ErrorOutput` encoding: the synthesized `Encodable` omits a nil optional,
    so the key is absent rather than `null`.
- `threemd convert <input> <output> [--format text|binary|text-container] [--lzfse] [--force]` decodes any supported
  input with `DocumentStorageCodec.decode` and writes `.text`, `.binary` (kind 2) or `encodeTextContainer` (kind 1),
  all with standard limits.
  - Without `--format`, an output path ending in `.3md` means text and one ending in `.3mdb` means binary. When the
    format cannot be inferred (any other extension, or an output of `-`), `convert` prints its usage line to stderr
    and exits 1 without reading the input.
  - `--lzfse` applies to `binary` and `text-container`. With text output (given or inferred), `convert` prints its
    usage line and exits 1. Where LZFSE is missing (Linux), the encode fails with `compressionUnavailable` and exits 1.
  - An existing output file is refused (exit 1, file unchanged) unless `--force`. The output is written to a temporary
    file in the same directory and renamed, so a failure leaves no output file. An output of `-` writes to stdout and
    requires `--format`.
  - A decode or encode failure is a storage failure as above (`<path>` is the input path for a decode failure and the
    output path for an encode failure). `convert` has no `--json`.
- `threemd inspect [--json] <file>` reads the header with `containerInfo`, then decodes the whole input with
  `DocumentStorageCodec.decode` (standard limits, for text input too). Exit status 0 when the decode succeeds, 1
  otherwise. A failed decode is reported inside the output on stdout, not as the storage failure line on stderr. JSON
  output (`--json`, sorted keys as today) has exactly one of three shapes:
  - Binary input of at least 40 bytes: `format` (`"binary"`), `byteCount`, `containerVersion`, `payloadKind`
    (number), `payloadKindName` (`DocumentPayloadKind.description`: `canonicalText`, `structuredDocument` or
    `reserved(N)`), `supported` (whether the kind is in `supportedPayloadKinds`), `compression`, `flags`, `reserved`,
    `encodedPayloadByteCount`, `decodedPayloadByteCount` (numbers), `checksum` (8 lowercase hexadecimal digits, as in
    the golden manifests) and `decode`.
  - Binary input shorter than 40 bytes (magic present, so `containerInfo` throws `invalidContainer`): the same keys,
    with every header field and `supported` written as JSON `null` (the output type needs a custom `encode(to:)` with
    `encodeNil`, because the synthesized one would omit them), and `decode` reporting `invalidContainer`.
  - Text input (no magic): `format` (`"text"`), `byteCount` and `decode` only.
  - `decode` is `{"ok": true, "planes": N}` or `{"ok": false, "error": {...}}` with the `ErrorOutput` fields above, so
    a CRC failure shows `"code": "checksumMismatch"`.
  - Plain output prints the same fields one per line (`payload kind: 2 (structuredDocument, supported)`, `checksum:
    0x8A5B3B70`, then `decode: ok (2 planes)` or `decode: checksumMismatch: <description>`).
- The hosted web viewer and the `<three-md>` element stay text-only in 2.1.

## Why this design

`research.md` records the alternatives and measurements. In brief: the flat record layout was the fastest of three
prototyped layouts in both measured languages and the simplest to make canonical; tagged numbers keep exact bits with
no decimal conversion (94.6% of measured coordinates are small integers); byte-order keys make the written bytes
independent of Unicode tables while still rejecting equivalent spellings; exact text metrics and Phase Q keep validity
equal to text; and a full decode of a 4 MB file already takes 6 to 10 ms, so a lazy layout costs more than it saves.

## From the change's testing.md

# Testing

Every item runs in Swift, TypeScript and Rust unless it says otherwise. Unless its row names another place, it is
wired into `fledge lanes run verify` (and therefore the Linux workflow and Trust). Three kinds of item run elsewhere:
the performance gate runs in its own `perf` lane and workflow (only its size gate G6 also runs in the unit tests);
the ThreeMD 2.0.0 compatibility job runs as `fledge run compat-2-0` and the `compat-2-0` Linux job, not in the
verify lane; and the platform checks that need a particular runner run there (the i686 Rust test in `linux.yml`, the
arm64_32 compile in `perf.yml`). `fledge trust verify` must pass on the exact tip before the work is called
complete. All evidence below is **planned**; implementation replaces "Planned" with the result, the commit and the
counts. "Test-plan section N" means `docs/design/threemd-2.1/test-plan.md`.

## Test layers

| Layer | What it checks | Where |
|---|---|---|
| Goldens | 54 kind-2 files (45 anchors in `conformance/structured/`, 4 `conformance/extensions/*.structured.3mdb`, 2 `Examples/Extensions/*.structured.3mdb`, 3 worked examples). Per port and file: (1) `encode(D, .binary(.none))` equals the file; (2) `decode(file)` equals D, compared on `utf8` and number bits in Swift, `documentsEqual` plus `Object.is` in TypeScript, `==` in Rust; (3) `encode(decode(file))` equals the file; (4) `containerInfo` reports version 1, kind 2, compression 0, flags 0, reserved 0, lengths `bytes − 40` and the manifest CRC; (5) where a `textContainerFile` exists, it decodes to D and `encodeTextContainer(D)` equals it; (6) composition envelopes decode as compositions and re-encode to the profile text; (7) SHA-256 equals the manifest | `DocumentStorageStructuredTests.swift`, `js/test/structured.test.ts`, `rust/tests/structured.rs` |
| Vectors | 156 vectors of `conformance/structured/vectors.json` (142 hostile and edge, 14 limit edges; 29 carry `limits`; 131 errors and 25 `ok`), each decoded under its own limits and required to give `expected` | the same three suites, and the interchange driver |
| Unit checklist | Var boundaries; number forms; CRC; Swift UTF-8 rule; chunked UTF-8; TypeScript two-call chunked decoding; segment scanner; metrics; key order and equivalence; canonical numbers; `containerInfo`; `encodeTextContainer`; writer edges; LZFSE (Swift on Apple) | the same three suites |
| Fuzz | P1 to P8 (below) with fixed seeds | the three suites and the interchange step |
| Limits, cancellation, memory, platforms | cancellation points; amplification; memory under 4 times the input; buffer ownership; 32 concurrent tasks; i686 and arm64_32 arithmetic; Linux | the three suites, `linux.yml`, `perf.yml` |
| Interchange | protocol `3md-interchange-2`, catalog `3md-interchange-catalog-2` (83 cases), nine writer and reader pairs for `binaryHex` and `textContainerHex`, vector replay, fixed protocol cases, `structuredReplay`, files cases | `swift run threemd-interchange` |
| 2.0.0 compatibility | v2.0.0 adapters and v2.0.0 libraries on the anchors and vectors | `fledge run compat-2-0`, `linux.yml` job `compat-2-0` |
| CLI | binary input, storage errors, `convert`, `inspect` | `Tests/ThreeMDTests/CLITests.swift` (macOS and Linux) |
| Element bundle | markers absent, at most 50,000 bytes, drift check | `scripts/check-element-bundle.mjs` |
| Migrations | every existing assertion that assumed `.binary` meant kind 1 (test-plan section 10, `docs/design/threemd-2.1/test-plan.md`) | existing Swift, TypeScript and Rust tests |
| Performance gate | G1, G2, K1, G4, G6 on five gated inputs | `fledge lanes run perf`, `.github/workflows/perf.yml` |

### Differential properties

| ID | Property | CI volume | Release volume |
|---|---|---|---|
| P1 | Totality: every mutated input gives a value or exactly one typed error | 10^4 per port | 10^6 per port |
| P2 | Canonical bijection: `decode(x) = D` implies `encode(D) == x` | all accepted mutants | all accepted mutants |
| P3 | Text agreement: decoded values equal the bounded text decode of their canonical text | all | all |
| P4 | Cross-language outcomes: the three ports give the same code for every mutant and the same bytes on re-encode | 3 × 10^4 | 10^6 |
| P5 | Writer and reader agree: `encode(D, L)` succeeds exactly when `decode(encode(D, L), L)` does | 10^4 | 10^6 |
| P6 | Equivalence with the 2.1 `validate` under standard and random lowered limits, and decode equals the text decode | 10^4 + 3 × 10^4 per port | 10^6 per port |
| P7 | Cross-language writers: same code and identical bytes for documents without equivalent keys or lone surrogates | 2 × 10^4 | 2 × 10^5 |
| P8 | Number canonicality: form selection and bit-exact round trip agree; Rust `canonical_number` equals TypeScript | 10^5 | 10^7 |

P4 and P7 exclude inputs with canonically equivalent keys, LZFSE and code points outside Unicode 13.0. A failing case
is minimized and added to `vectors.json`. Release-volume counts and seeds go to
`docs/evidence/release-2.1.0/fuzz.json`.

## Requirement evidence

| Requirement | Canonical requirement | Planned tests | Evidence |
|---|---|---|---|
| SB-01 Container and payload kinds | REQ-ThreeMD-037 | Golden check 4; vectors for version 2 and kinds 0, 3, 4 and 255; catalog case `invalid-binary-kind-3`; `specsync check --strict` on the SPEC 1.2 contract | Planned |
| SB-02 Decoder check order | REQ-ThreeMD-037 | Container vectors D4 to D13, including kind 3 with a corrupt CRC (the kind wins), `container-decoded-over-2dmax-bad-crc` (the bound wins) and decoded length `Emax − 39`; the D10 boundary limit vector; Swift LZFSE test of the kind-2 bound on compressed input; the compatibility job (2.0 readers stop at D6) | Planned |
| SB-03 Primitive encodings | REQ-ThreeMD-037 | Unit Var tests at 0, 127, 128, 16,383, 16,384, 2,097,151, 2,097,152 and 2^28 − 1 and every V1 to V3 rejection; form selection for the boundary list (−0, ±2^27, 2^24 + 1, 0.1, 2^53 + 2, 5e-324 and others); zigzag edges; vectors for Var, Count and remaining (remaining + 1 with 1- and 2-byte Vars), strings, flags and numbers; Swift Count tests with `Int32` values; P1 | Planned |
| SB-04 Payload layout | REQ-ThreeMD-037 | Golden checks 1 to 3; worked examples (CRCs `8A5B3B70`, `DB5A2326`, `649EB26B`); vectors for count framing, `count-planes-over-pmax-and-remaining` and the S10 trailing byte | Planned |
| SB-05 Key byte order and equivalence | REQ-ThreeMD-037 | Vectors `order-*` (decreasing, identical, NFC order, UTF-16 order), equivalence (`e` + U+0301 with U+00E9, `K` with U+212A, the same for attributes) and the valid mixed set; `worked-keys`; unit comparison of byte order against code point and `utf8` order and of equivalence against `normalize("NFC")`, `nfc()` and `Set<String>`; per-port writer vectors (TypeScript merge payload `00 01 31 00 01 03 65 cc 81 04 6c 61 73 74 00`; Rust `BTreeMap` with both spellings is `invalidDocument`; Swift dictionary keeps one entry) | Planned |
| SB-06 Representability rules | REQ-ThreeMD-037 | Vectors for R2, R3, R9, duplicate z, preamble without planes, G1 to G6 (blank edges with NBSP and U+3000, `@plane` forms, fence cases including a backtick fence holding `~~~`, open fences) and Phase Q (`a'b`, `a"b`, `a''b`, `a'b c'd`, `"x y"`, injected `z=` and `label=`); unit segment scanner against the 2.0 parser on 100,000 random bodies; P6 | Planned |
| SB-07 Canonical encoding and determinism | REQ-ThreeMD-037 | Golden checks 1 and 3; P2; P4 re-encode; P7 identical bytes; nine-pair `binaryHex` equality; `ok` vectors whose `binaryHex` equals the vector file | Planned |
| SB-08 Decoding phases and precedence | REQ-ThreeMD-037 | Precedence vectors (L0 over L3, L3 over L4, L4 over L5, field order across planes, Phase S before Phase L); unit metrics against the real 2.0 writer on every Example and 100,000 generated documents (Swift 10,000); TypeScript result shape (property order, `Object.create(null)`, `__proto__` as an own key); P4 | Planned |
| SB-09 Text equivalence | REQ-ThreeMD-037 | P3, P5 and P6 under standard and lowered limits with 0 disagreements and 0 value mismatches; golden check 2 | Planned |
| SB-10 Writer | REQ-ThreeMD-038 | Unit writer tests: W1b at `Emax` 39, exact `Emax`, `Emax − 1`; −0 payload `00 01 31 00 00 01 01 00 00 01 61`; TypeScript `unsupportedCompression` for identifier 7; TypeScript and Rust `compressionUnavailable` after the self-check; TypeScript lone surrogates in every string field and in a merge-dropped value; P5, P6, P7 | Planned |
| SB-11 Compression bound | REQ-ThreeMD-038 | Swift (Apple) LZFSE round trips, a compressed file whose uncompressed payload exceeds `Emax − 40` (`oversizedOutput`), concatenated and truncated streams, declared sizes `payload ± 1`; the `requiresNoLZFSE` vector on TypeScript, Rust and Swift on Linux; migrated `DocumentStorageCompressionTests` | Planned |
| SB-12 Limits | REQ-ThreeMD-037 | `limits/` vectors (Dmax = T, Lines, Planes, R on the longest directive, Emax = file size, the preamble at R 31 and 30, the D10 boundary, 80 empty planes under `Emax = 1000`); P6 lowered limits; the file-resolver test with a kind-2 branch expecting `tooManyPlanes` | Planned |
| SB-13 Errors | REQ-ThreeMD-037 | `expected` and `errorType` of every vector; composition decode of kind-1, kind-2 and kind-3 envelopes; Swift description tests for `invalidContainer` and `unsupportedPayloadKind`; catalog `expectedError` values; CLI `error.code` values | Planned |
| SB-14 Cancellation | REQ-ThreeMD-037 | Cancellation before entry, mid-CRC on 64 MiB, inside a 1 MiB scalar scan, between UTF-8 chunks of an 8 MiB body, before plane k of 65,536, in Phase L, around a Phase Q parse, mid-emission and mid-self-check, each with no partial output and an identical decode afterwards; chunked UTF-8 tests at 65,535, 65,536, 65,537 and 200,000 bytes with a 4-byte scalar on every boundary position; the TypeScript two-call test (`E2 82` then `AC 62`) on Node and Bun | Planned |
| SB-15 Resource bounds and platforms | REQ-ThreeMD-037 | Amplification test (65,536 planes, Phase Q parse count 0, under 1 second); memory under 4 times the input for the 64 MiB worst cases; `cargo test --target i686-unknown-linux-gnu --test structured`; `xcodebuild ... ARCHS=arm64_32 build` on the macOS perf job; Swift 32-task concurrency (TSan) and Rust threaded tests | Planned |
| SB-16 Compatibility with 2.0 | REQ-ThreeMD-038 | Golden check 5; `encodeTextContainer` byte-equal to every kind-1 anchor and with the 2.0 error order; SHA-256 of every committed 2.0 `.3mdb` unchanged; existing text and kind-1 suites unchanged; nine-pair `textContainerHex`; the compatibility job | Planned |
| SB-17 Compositions and kind 3 | REQ-ThreeMD-038 | Golden check 6; vectors `container-kind-3*`; catalog case `invalid-binary-kind-3`; files cases with kind-2 bundles, a text-container leaf and a refused kind-3 child; `DocumentCompositionCodecTests` on `shared-grove.structured.3mdb` | Planned |
| SB-18 Unicode guarantee | REQ-ThreeMD-039 | `generate.mjs --check` rejects strings outside `unicode-13.0-assigned.json`; P4 and P7 filters; per-port skew vectors (U+0897 after U+0316; U+10D50 and U+10D70) only in single-port suites; Unicode versions recorded in CI and release receipts | Planned |
| SB-19 Public API additions | REQ-ThreeMD-039 | TypeScript export-surface test (exactly the two new names); Rust re-exports and `Send + Sync` assertions; Swift strict-concurrency build with `Sendable` types; doc tests; `specsync check --require-coverage 100` | Planned |
| SB-20 Header inspection only | REQ-ThreeMD-039 | Unit `containerInfo`: no magic, 8 to 39 bytes with the magic, 40 bytes and more including a reserved kind and nonzero flags reported without error; golden check 4; CLI `inspect` | Planned |
| SB-21 Conformance fixtures | REQ-ThreeMD-040 | Golden checks 1 to 7 in every port; all 156 vectors; `generate.mjs --check` in the verify lane, which rebuilds the `sizes.json` inputs with `scripts/bench/generate-synthetic.mjs` and `generate-sculpt.mjs` (each asserts its pinned SHA-256) | Planned |
| SB-22 Differential properties | REQ-ThreeMD-040 | P1 to P8 at CI volume on every push; release volume once on the release tip; `fuzz.json` | Planned |
| SB-23 Interchange protocol 2 | REQ-ThreeMD-040 | Driver totals asserted against `conformance/interchange/README.md`; the five fixed protocol cases (`limits: null`, unknown field, `1.5`, `0`, `limits` on a files request); vector replay with per-vector limits; `structuredReplay`; files cases; `InterchangeConformanceTests` (83 cases, 34 invalid) | Planned |
| SB-24 2.0.0 compatibility job | REQ-ThreeMD-040 | Part 1: v2.0.0 adapters return `unsupportedPayloadKind` for 54 anchors and 4 composition envelopes and `expected20` for 127 vectors; part 2: v2.0.0 library harnesses return `expected20` for 156 vectors under their limits | Planned |
| SB-25 CLI binary input | REQ-ThreeMDCLI-011 | `validate`, `info`, `html`, `links`, `check-links` on `worked-document.3mdb` match the canonical text output and on `canopy.3mdb` work; a corrupt CRC gives the exact stderr line and, with `--json`, `checksumMismatch` with `detail` and `line` absent; kind 3 gives `detail` `"3"`; `invalidText` gives the inner code and line; `invalidDocument` gives its detail; binary standard input; existing text behavior unchanged | Planned |
| SB-26 CLI convert | REQ-ThreeMDCLI-012 | Text to binary, binary to text, binary to text-container and back, byte-equal to the library; extension inference; `--format` override; uninferable output and `-` without `--format`; `--lzfse` with text output; existing output without `--force`; `compressionUnavailable` on Linux; stdout output; no output file after a failure | Planned |
| SB-27 CLI inspect | REQ-ThreeMDCLI-013 | Text, kind 1, kind 2, corrupt CRC and truncated header, plain and `--json`; JSON key snapshots for the three shapes; exit status follows `decode.ok` | Planned |
| SB-28 Element bundle invariant | REQ-ThreeMDElement-022 | `scripts/check-element-bundle.mjs`: markers absent, size at most 50,000 bytes, drift check | Planned |
| SB-29 Performance floors | REQ-ThreeMD-041 | Perf gate rows G1, G2, K1 and G6 on the corpus aggregate, largest and median Example, synthetic-2000 and sculpt-4096 for Swift, Node 24, Bun 1.4.2 and Rust; G6 unit test from `sizes.json` | Planned |
| SB-30 Performance gate in CI | REQ-ThreeMD-041 | `perf.yml` runs on `macos-15` and Linux; two calibration receipts and the calibrated macOS table committed; `gate.mjs` blocking behavior (G6 always, floors with `--blocking true`, ceilings after calibration, unpinned toolchain fails) | Planned |
| SB-31 Fast CRC | REQ-ThreeMD-041 | CRC check value, 10,000 random buffers at every alignment against a bytewise reference, kind-1 anchors unchanged; K1 in the perf gate; Swift `Data` slice decode | Planned |
| SB-32 Rust canonical numbers | REQ-ThreeMD-041 | `numeric-powers.json` test in all three ports (4,318 of 4,318); the 45 numeric vectors; the 3 tie vectors of `rust/tests/extensions.rs`; P8 | Planned |
| SB-33 Swift frozen whitespace set | REQ-ThreeMD-041 | Swift test pinning the 19 W scalars and the 6 excluded spaces; full Swift suite and interchange gate unchanged on macOS and Linux | Planned |
| SB-34 Existing tests and fixtures | REQ-ThreeMD-040 | The migrations of test-plan sections 10.1 to 10.5 (`docs/design/threemd-2.1/test-plan.md`) (writer assertions on `encodeTextContainer` plus kind-2 siblings; kind row 3 for header corruption; the `tooManyPlanes` branch); full suites green | Planned |
| SB-35 Documentation | REQ-ThreeMD-042 | Docs drift checks after `scripts/build-docs-3md.mjs`; an agent review pass (recorded as an agent review, not a human review) that every binary statement names its kind and every ratio names language, runtime and baseline | Planned |
| SB-36 Verification and 2.1.0 release | REQ-ThreeMD-042 | `fledge lanes run verify`, the Linux workflow and macOS suites, the compatibility job and the perf workflow on one tip; `fledge trust verify` (Trust 1.2.2); `specsync check --strict --force --require-coverage 100`; `cargo package --list` and `bun pm pack --dry-run` show 2.1.0; evidence under `docs/evidence/release-2.1.0/` | Planned |

## Manual checks

These are agent checks, recorded as the executing agent's review and never as a human review.

- Read the rendered SPEC.md 11.3 against the worked examples (offsets, CRCs, metrics).
- Read the README, migration guide and release notes for kind names, quoted ratios and the 2.0 reader message.
- Confirm on the release tip that the CI receipts record each runtime's Unicode version and toolchain.

## Pre-implementation evidence

The specification package's prototypes (Mac Studio M1 Ultra, Node 26.10, Bun 1.4.0, Rust 1.95, Swift 6.3.3) already
showed: the 54 goldens byte-identical across TypeScript, Rust and Swift writers and equal to each port's 2.0 bounded
text decode; 156 of 156 vectors in TypeScript and Rust and 155 of 155 in Swift (the LZFSE vector skipped); the 2.0.0
readers of all three languages agreeing on `expected20`; P6 in TypeScript with 0 disagreements on 100,000 documents
under standard limits and 300,000 under lowered limits; P7 with 0 mismatches on 223,875 documents (TypeScript
against Rust); P4 with identical outcomes in all three ports on 34,200 and 102,600 mutants; and the fixed Rust number
spelling equal to TypeScript on 1,003,863 values. These results justify the plan; they are not implementation
evidence and do not fill any row above.

## Where these lessons go

- `specs/ThreeMD/context.md`
- `specs/ThreeMDCLI/context.md`
- `specs/ThreeMDElement/context.md`
