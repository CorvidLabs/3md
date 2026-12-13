# Lesson bundle: remove-the-absolute-storage-size-ceilings-so-a-1-gb-5-gb-or-any-document-the-process-can-hold-is-parsed-and-saved-in

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Remove the absolute storage size ceilings so a 1 GB, 5 GB, or any document the process can hold is parsed and saved in Swift, TypeScript, and Rust. Callers may still set a lower limit. Length and count integers grow past 256 MB. Coordinate integers stay at 4 bytes.
- **Kind**: Feature
- **Specs**: ThreeMD
- **Paths**: SPEC.md, specs/ThreeMD, Sources/ThreeMD/DocumentStorage.swift, Sources/ThreeMD/DocumentStorageCodec.swift, Sources/ThreeMD/DocumentStorageStructured.swift, js/src/storage.ts, js/src/structured.ts, rust/src/storage.rs, rust/src/structured.rs, Tests/ThreeMDTests, js/test, rust/tests, rust/src/structured.rs, README.md, docs/MIGRATION-2.1.md, docs/readme
- **Acceptance**: Default limits parse and save a document larger than 64 MiB, including a real 1 GB round trip and a 5 GB limit value, as text and as kind 2. Non-positive limits are still rejected. Callers can still set a lower limit. Small kind-2 files stay byte-identical. Coordinate integers stay 4 bytes. A length above 256 MB uses a longer integer. CI does not allocate 1 GB or 5 GB.

## Evidence

- Verification commit: `dcc89929b1fec46bb9f4cd40bbb0a2294912acd4`
- Base commit: `d5f0730696b5da6da8f4e6181b1c4f24485cfcf4`
- Verified by: `specsync check --spec ThreeMD`

## From the change's context.md

# Context

ThreeMD 2.1 storage refused any input longer than 64 MiB (67,108,864 bytes). The same absolute ceiling covered decoded bytes. Records stopped at 8 MiB and could be raised only to 64 MiB. Planes stopped at 65,536 and physical lines at 100,000. A 1 GB document, including a cube of 1024 by 1024 by 1024 letters, was refused before the payload was read.

The request is to parse and save a 1 GB document, a 5 GB document, or any larger document the process can hold. A new smaller cap is not a fix. Callers can still pass a lower positive limit. Zero and negative limits stay `invalidLimits`.

Composition profile ceilings (1,024 definitions, 20 MiB profile bytes, and the rest of SPEC.md 12.2) and edit budgets (4,096 operations, 64 MiB diagnostic and payload bytes) stay. They are not the document storage path.

Kind 2 is not yet tagged. Widening length and count integers before `v2.1.0` does not break a published kind-2 reader. Existing small kind-2 files stay byte-identical because small values keep their minimal encoding and coordinate integers stay 4 bytes.

On a 32-bit process the host integer stops near 2 GiB. That is the language. JavaScript rejects a limit above `Number.MAX_SAFE_INTEGER`. A hostile file can exhaust memory. The library does not add a hidden stop to prevent that.

This work is on `leif/uncapped-documents` in the `fix-main-clippy` worktree, based on `d5f0730`. It does not tag `v2.1.0`, does not merge pull request 73, and does not touch the primary checkout.

## From the change's design.md

# Design

## Defaults

`DocumentDecodeLimits.standard` (Rust `Default`) sets all five fields to the host maximum. The constructor rejects only a non-positive value. TypeScript also rejects non-integers and values above `Number.MAX_SAFE_INTEGER`, because a JavaScript bitwise or shift path cannot be trusted with those numbers. Length arithmetic uses multiply and divide.

`data.count <= limit` is true for every buffer the process can allocate when the limit is the host maximum. Writers size their buffers from the document estimate. They do not allocate `Int.max` or `usize::MAX` up front.

## Kind-2 decoded bound

D10 for kind 2 is `min(maximumEncodedBytes − 40, 2 × maximumDecodedBytes)`. Swift, TypeScript, and Rust saturate the subtraction and the product. `2 * Int.max` and `2 * Number.MAX_SAFE_INTEGER` must not wrap.

## Integers

One LEB128 routine used to serve lengths, counts, and form-1 coordinates, capped at 4 bytes (2^28 − 1). A 256 MB string needs a 5th byte, so that cap made a large document unrepresentable even after the byte ceiling was removed.

Length and count readers accept at most 10 bytes and accumulate a `UInt64` / `u64`. The last allowed byte rejects a continuation. A trailing zero byte is still `invalidContainer`. The host conversion is `oversizedOutput` when the magnitude fits in 64 bits and not in `Int` or `usize`.

Coordinate form 1 calls the same reader with a maximum of 4 bytes. Zigzag of −2^27 remains `ff ff ff 7f`. `ff ff ff ff 01` is a valid length and an invalid coordinate.

Writers emit the minimal form. Values that already fit in 4 bytes are unchanged, so committed kind-2 goldens stay byte-identical.

## What stays capped

`DocumentCompositionLimits` and `DocumentEditLimits` keep their absolute ceilings. File composition's standalone `resolvePath` and `ledger` read `DocumentDecodeLimits.standard.maximumRecordBytes`. After this change that check accepts any path the process can hold. The profile byte budget is still `maximumProfileBytes`.

## Samples that still use 64 MiB

Cancellation and memory tests that used to depend on the default ceiling now pass an explicit 64 MiB encoded or decoded limit, an explicit 100,000-line limit, or an explicit 8 MiB record limit. Those files are samples of the algorithm. They are not a product cap.

## From the change's testing.md

# Testing

## Requirement evidence

| ID | Canonical | Evidence |
| --- | --- | --- |
| UC-01 | REQ-ThreeMD-043 | Swift `testADocumentPastTheOldCeilingRoundTrips`, Rust `a_document_past_the_old_ceiling_round_trips`, TypeScript "a document past the old 64 MiB ceiling round-trips". Each encodes and decodes a body of 64 MiB + 1 letters as text and as kind 2, and a document of 100,001 lines of `a`. A local cube of 1024 by 1024 by 1024 letters was encoded and decoded as text and as kind 2 in Swift, TypeScript, and Rust, and the three writers produced the same bytes (text 1,074,804,681, kind 2 1,074,796,532). Rust also saved one plane of 5,368,709,120 letters `a`. Those runs are not committed. |
| UC-02 | REQ-ThreeMD-043 | Swift `testLimitsArePositiveAndHaveNoAbsoluteCeiling`, the Rust test above, and the TypeScript constructor test accept a 5 GB limit value and reject 0. TypeScript also rejects `Infinity` and `Number.MAX_SAFE_INTEGER + 1`. |
| UC-03 | REQ-ThreeMD-043 | Swift and Rust unit-test the bytes of 2^28 and of 5 GB without allocating them. TypeScript decodes a 5-byte length of 2^28 with no body as `lengthMismatch`, and ten continuation bytes as `invalidContainer`. `var-five-bytes` expects `lengthMismatch`. |
| UC-04 | REQ-ThreeMD-043 | Existing kind-2 goldens. Coordinate `ff ff ff ff 01` stays `invalidContainer` in the TypeScript `withZ` case and the Rust `coordinate_var` case. `var-four-continuation-truncated` is a length and expects `lengthMismatch`. |
| UC-05 | REQ-ThreeMD-043 | Swift `testStandalonePathsAndLedgersPastTheOldRecordSizeAreSaved`, the Rust file-composition path test, and the TypeScript ledger test save an 8 MiB + 1 path. Composition `limits-invalid-above-ceiling` still rejects 1,025 definitions. |
| UC-06 | REQ-ThreeMD-043 | Review of SPEC.md, `specs/ThreeMD/ThreeMD.spec.md`, README.md, `docs/MIGRATION-2.1.md`, and `docs/FILE-COMPOSITION.md`. |

## Commands

- `swift test --filter DocumentStorageBoundsTests`
- `swift test --filter DocumentFileCompositionTests`
- `bun test js/test/storage.test.ts js/test/structured.test.ts js/test/file-composition.test.ts`
- `cargo test --test extensions a_document_past_the_old_ceiling_round_trips`
- `cargo test --test structured`
- `fledge trust verify` before the change is called complete

CI does not allocate 1 GB or 5 GB. The 64 MiB memory and mid-CRC samples keep an explicit limit.

## Requirement evidence

| Requirement | Canonical requirement | Planned tests | Evidence |
|---|---|---|---|
| No absolute storage ceilings | REQ-ThreeMD-049 (renumbered from 043 during the 2026-12-13 archive sweep; 043 was claimed in the living tree by the gdscript record) | Default limits encode/decode 64 MiB + 1 letters and 100,001-line documents in Swift, TypeScript and Rust; 5 GiB accepted, zero rejected; widened LEB128 vectors (`80 80 80 80 01`, `80 80 80 80 14`, `ff ff ff ff 01`); kind-2 D10 saturation; local 1 GB round trip | Done — merged as PR #73 with its tests and updated fixtures; SPEC.md/module spec/README describe the default; `fledge trust verify` exit 0 on the 2026-12-13 tree |

## Where these lessons go

- `specs/ThreeMD/context.md`
