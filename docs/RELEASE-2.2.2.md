# ThreeMD 2.2.2 release

2026-12-13. Leif requested the release and authorized publishing the crate to
crates.io from the maintainer's machine (the `CRATES_IO_TOKEN` repository
secret remains unset, so the cargo-publish workflow stays idle).

## What ships

The Rust `threemd` crate only. No format, API, grammar, fixture, or behavior
change; Swift and TypeScript stay the 2.1.0 library.

- LIBRARIES-9 autoresearch session (PR #102): 37 runs, 17 kept. Parse 37.1 ->
  101.0 MiB/s, encode 22.1 -> 94.2 on the committed performance-gate workloads.
- Hardware CRC32 + validated UTF-8 gateway (PR #106): parse 116.5 MiB/s,
  encode 104.8 MiB/s. kind-2 decode +33% and kind-2 encode +37% from the
  AArch64 `__crc32d` path (runtime-detected; slicing-by-16 fallback elsewhere);
  +6% each from the ASCII-proven UTF-8 gateway.
- Combined: 3.1x parse, 4.7x encode vs the 2.2.1 crate. Parity 100%: every
  keep passed the full Rust conformance and interchange suites
  byte-identically.

## Unsafe policy

Leif's typed gate decision (pi chat, 2026-12-13) scoped the lift:
`#![forbid(unsafe_code)]` -> `#![deny(unsafe_code)]`, unsafe allowed only in
`checksum::update` (AArch64 CRC path) and `validated` (UTF-8 gateway), each a
named `#[allow(unsafe_code)]` function with a safety argument. Any other
unsafe is a compile error. Record:
`knowledge/journal/2026-12-14-scoped-unsafe-lift-crc32-utf8.md`.

## Verification

- `cargo test` in `rust/`: all suites green at every step (conformance,
  interchange, structured, editing, extensions, file-composition), including
  the CRC bytewise-reference tests across every alignment and lane length.
- `fledge trust verify`: passed on the release tree (2026-12-13).
- Hosted CI green on the release PR before the tag (repo rule).

## Publish order

1. This commit merges to main through its PR; tag `v2.2.2` follows CI.
2. The tag publishes the GitHub release; the npm publish workflow and the
   post-release formula workflow ship 2.2.2.
3. `cargo publish` runs from the maintainer's machine (credentials local).
4. The public-docs update (README, docs.3md, REQ-ThreeMD-044) follows as its
   own change, matching the 2.2.1 pattern.
