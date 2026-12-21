# Lesson bundle: add-3md-v2-3-0-kind-2-plane-index-and-cli-encode-decode-inspect-bundle-commands

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Add 3md v2.3.0 kind-2 plane index and CLI encode decode inspect bundle commands
- **Kind**: Feature
- **Specs**: ThreeMDCLI, ThreeMD
- **Paths**: Sources/CLI/main.swift, Sources/ThreeMD/DocumentStorageCodec.swift, Sources/ThreeMD/DocumentStoragePlaneIndex.swift, Tests/ThreeMDTests/DocumentStoragePlaneIndexTests.swift, rust/src/storage.rs, rust/src/structured.rs, specs/ThreeMD/ThreeMD.spec.md, specs/ThreeMDCLI/ThreeMDCLI.spec.md
- **Acceptance**: Swift 326/326 tests, Rust all tests, swift-format, clippy, CLI smoke, and specsync check --strict (100% coverage) all pass

## Evidence

- Verification commit: `47811ed6dbf048b68c1f172e6e84384e2499880e`
- Base commit: `05d59463a24dc9e32b75e1658f20fa6bbef51a19`
- Verified by: `specsync check --spec ThreeMD --spec ThreeMDCLI`

## From the change's context.md

# Context

## Problem

Agents and CLI users working with multi-plane `.3mdb` bundles need fast single-plane random access without decoding every plane body, plus CLI commands to encode, decode, inspect, and bundle `.3mdb` containers.

## Goal

Add targeted kind-2 single-plane partial reads and plane indexing in Swift (`DocumentStoragePlaneIndex.swift`) and Rust (`rust/src/storage.rs`, `rust/src/structured.rs`), plus `threemd encode|decode|inspect|bundle` CLI subcommands.

## Non-goals

- Breaking backwards compatibility with existing v1 kind-2 `.3mdb` files.

## From the change's design.md

# Design

Kind-2 structured payloads encode length-prefixed `Var` spans for each plane's attributes and body. `PlaneScanner` (Swift) and `structured::decode_plane_by_z` / `plane_index` (Rust) skip non-matching plane spans without UTF-8 decoding or string allocation, giving sub-millisecond single-plane fetches while remaining 100% compatible with existing v1 kind-2 `.3mdb` files.

## From the change's testing.md

# Testing

## Verification plan

- `swift test` (326/326 passed)
- `swift-format lint --strict --recursive Sources Tests Package.swift` (0 warnings)
- `cargo test --all-targets && cargo test --doc` in `rust/` (all passed)
- `cargo fmt --check && cargo clippy --all-targets -- -D warnings` in `rust/` (0 warnings)
- `specsync check --strict` (4/4 specs passed, 342/342 exports, 56/56 files, 100% coverage)
- CLI end-to-end smoke on `docs.3md` (`encode`, `inspect`, `decode --plane`, `bundle`)

## Where these lessons go

- `specs/ThreeMDCLI/context.md`
- `specs/ThreeMD/context.md`
