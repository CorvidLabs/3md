---
module: ThreeMDCLI
version: 1
status: draft
files:
  - Sources/CLI/main.swift

db_tables: []
depends_on:
  - ThreeMD
---

# ThreeMDCLI

## Purpose

ThreeMDCLI is the command-line interface tool for the 3md file format. It provides subcommands to parse, validate, extract metadata and links, render `.3md` files to HTML, and work directly with kind-2 binary `.3mdb` containers (`encode`, `decode`, `inspect`, and `bundle`).

## Public API

### Subcommands

| Subcommand | Arguments | Description |
|------------|-----------|-------------|
| `validate` | `[--json] <file>` | Parses the `.3md` file. Prints "ok" (or JSON) and exits 0 on success. Exits 1 with the error on failure. |
| `info` | `[--json] <file>` | Prints document metadata (version, axis, title, plane count) and details about each plane. |
| `html` | `<file>` | Renders the parsed document into standalone HTML5 and prints to stdout. |
| `links` | `[--json] <file>` | Extracts and prints all cross-plane links and link graph structure. |
| `check-links` | `[--json] <file>` | Validates all cross-plane links. Exits 1 if there are dangling links. |
| `encode` | `[--compression none\|lzfse] <input.3md> -o <output.3mdb>` | Encodes `.3md` text (or existing `.3mdb`, or `-` for stdin) into a kind-2 binary `.3mdb` container. |
| `decode` | `[--plane <z>] <input.3mdb>` | Decodes `.3mdb` (or `.3md`, or `-` for stdin) back to canonical `.3md` text, or extracts a single plane via `DocumentStorageCodec.decodePlane` when `--plane <z>` is passed. |
| `inspect` | `[--json] <input.3mdb>` | Reads the binary container header with `DocumentStorageCodec.containerInfo` and indexes all planes with `DocumentStorageCodec.planeIndex` without decoding kind-2 plane bodies or rendering text. |
| `bundle` | `[--json] [--compression none\|lzfse] <dir-or-files...> -o <output.3mdb>` | Bundles multiple `.3md`/`.3mdb` files or a directory of files into a kind-2 `.3mdb` container (resolving `3md-files` ledgers via `DocumentFileComposition` when present, or combining planes into a multi-plane document with sequential `z` re-indexing on collisions). |

### encode

- `--compression` accepts `none` (default) or `lzfse` (also `--compression=<value>`).
- `-o` / `--output` specifies the destination `.3mdb` path (or `-` to write binary bytes to stdout).
- Decodes input via `DocumentStorageCodec.decode` and encodes via `DocumentStorageCodec.encode(..., format: .binary(compression:))`.

### decode

- Without `--plane`, decodes the input with `DocumentStorageCodec.decode` and prints canonical `.3md` text (`DocumentStorageCodec.encode(..., format: .text)`) to stdout.
- With `--plane <z>` (or `--plane=<z>`), validates that `<z>` is a finite number, calls `DocumentStorageCodec.decodePlane(data, z: z)`, and prints the plane's canonical `@plane` directive line followed by its body. Exits 1 when no plane matches `z`.

### inspect

- Reads raw bytes from `<input.3mdb>` (or `-` for stdin). Rejects non-binary inputs (when `containerInfo` returns `nil`) with exit code 1.
- Calls `DocumentStorageCodec.planeIndex` so kind-2 plane bodies are skipped without UTF-8 validation or text rendering.
- Plain output prints `container`, `kind`, `compression`, `encoded`, `decoded`, `planes`, and one summary line per plane (`z`, optional `label`/`x`/`y`, `attributes` when nonzero, `bytes`).
- JSON output (`--json`, pretty-printed, sorted keys) emits `containerVersion`, `payloadKind`, `payloadKindName`, `compression`, `compressionName`, `encodedPayloadBytes`, `decodedPayloadBytes`, `checksum`, `planeCount`, and `planes` (`[DocumentPlaneSummary]`).

### bundle

- Expands directory arguments recursively for `.3md` and `.3mdb` files sorted lexicographically by relative path; file arguments are included in order.
- When the first input document contains a `3md-files` metadata ledger, resolves the linked graph via `DocumentFileComposition.resolve`, wraps it via `DocumentCompositionCodec.document(for:)`, and encodes to kind-2 `.3mdb` (`mode: "composition"`).
- Otherwise collects all planes from all input documents (`mode: "multi-plane"`), preserving `z` positions when unique or re-indexing sequentially (`0, 1, 2, ...`) on collisions, falling back to the filename stem for unlabeled planes.
- With `--json`, emits `ok`, `mode`, `output`, `inputCount`, `planeCount`, `bytes`, and `inputs`.

## Invariants

1. If no arguments or an unknown subcommand is specified, the CLI prints usage information to stderr/stdout and exits with code 1.
2. When the `--json` flag is provided to `validate`, `info`, `links`, `check-links`, or `inspect`, all output is serialized as JSON to stdout.
3. On any parsing or validation failure (or check-links failure with dangling links), the tool exits with code 1.
4. Calling `threemd` with `--help`, `-h`, or `help` prints the usage summary to stdout and exits with code 0.
5. Specifying a file path of `-` redirects the tool to read the source from standard input.
6. Input is classified by its content, never by its extension: input that begins with the binary magic is decoded by `DocumentStorageCodec.decode` with standard limits, and all other input takes the 2.0 text path, whose behavior and output are unchanged byte for byte.
7. A storage failure prints one stderr line, `threemd: <path>: <code>: <description>`, and exits 1. With `--json`, stdout carries the existing `ErrorOutput` failure shape with the storage case name as `code`.
8. `convert` never leaves a partial or replaced output on failure: it refuses an existing output without `--force`, writes through a temporary file in the output directory and renames it, and exits 1 on a usage error before reading the input.
9. `inspect` reads the header with `containerInfo` and then decodes the whole input, reports a failed decode inside its output on stdout, and exits 0 exactly when the decode succeeds.

## Behavioral Examples

```
Given a valid .3md file
When "threemd validate <file>" is called
Then stdout prints "ok" and the command exits with 0
```

```
Given a .3md file with dangling links
When "threemd check-links <file>" is called
Then the command prints details of the dangling links to stderr and exits with 1
```

```
Given a request for help using "--help", "-h", or "help"
When "threemd --help" is called
Then stdout prints the usage text and the command exits with 0
```

```
Given conformance/structured/worked-document.3mdb (payload kind 2)
When "threemd validate", "info", "html", "links" or "check-links" is called on it
Then stdout is byte-equal to the same command on its canonical text
```

```
Given a kind-2 file with a corrupt CRC
When "threemd validate --json <file>" is called
Then the command exits 1 and error.code is "checksumMismatch", with no detail or line key;
without --json, stderr is exactly "threemd: <file>: checksumMismatch: <description>"
```

```
Given a file whose header declares payload kind 3
When "threemd validate --json <file>" is called
Then the command exits 1, error.code is "unsupportedPayloadKind" and error.detail is "3"
```

```
Given a text document doc.3md
When "threemd convert doc.3md doc.3mdb" is called
Then doc.3mdb holds payload kind 2, byte-equal to DocumentStorageCodec.encode with .binary
```

```
Given a 113-byte kind-2 file
When "threemd inspect <file>" is called
Then stdout shows "payload kind: 2 (structuredDocument, supported)", "checksum: 0x8A5B3B70" and "decode: ok (2 planes)",
and the command exits 0
```

## Error Cases

| Error | When | Behavior |
|-------|------|----------|
| `missingSubcommand` | Subcommand argument is omitted | Prints full usage to stdout and exits 1 |
| `unknownSubcommand` | Subcommand argument is not recognized | Prints error to stderr, usage to stdout, and exits 1 |
| `missingFile` | Subcommand's file argument is omitted | Prints subcommand-specific usage line to stderr and exits 1 |
| `fileNotFound` | File path does not exist on disk | Prints "threemd: file not found: '<path>'" to stderr and exits 1 |
| `invalidEncoding` | Input without the binary magic cannot be read as UTF-8 | Prints "threemd: cannot read '<path>' (is it valid UTF-8?)" to stderr and exits 1 |
| `parseError` | Text input contains malformed 3md syntax | Exits 1, printing parser error details (or structured JSON if `--json` was passed) |
| `storageError` | Binary input fails `DocumentStorageCodec.decode`, or `convert` fails to encode: any `DocumentStorageError` case, for example `checksumMismatch`, `unsupportedPayloadKind`, `lengthMismatch`, `invalidContainer`, `invalidUTF8`, `invalidText`, `invalidDocument`, `oversizedInput` or `compressionUnavailable` | Prints "threemd: <path>: <code>: <description>" to stderr and exits 1; with `--json`, prints the `ErrorOutput` failure with the storage `code`, `message`, and `detail` and `line` where the case has them |
| `convertUsage` | `convert` cannot infer the output format (another extension, or `-`, without `--format`), or `--lzfse` is combined with text output | Prints the `convert` usage line to stderr and exits 1 without reading the input or creating an output |
| `outputExists` | `convert` output path exists and `--force` is absent | Exits 1 and leaves the existing file unchanged |
| `inspectDecodeFailure` | `inspect` input fails to decode | Reports the failure in its `decode` field on stdout (plain or JSON) and exits 1 |

## Dependencies

- `ThreeMD` library, including `DocumentStorageCodec` (`decode`, `encode`, `decodePlane`, `planeIndex`, `containerInfo`), `DocumentPlaneSummary`, `DocumentFileComposition`, `DocumentCompositionCodec`, and `DocumentPayloadKind`
- Foundation

## Change Log

| Version | Date | Changes |
|---------|------|---------|
| 1 | 2026-07-07 | Initial spec for the CLI tool. |
| 2 | 2026-12-21 | Added `encode`, `decode [--plane <z>]`, `inspect [--json]`, and `bundle [--json]` subcommands for kind-2 binary `.3mdb` workflows. |
