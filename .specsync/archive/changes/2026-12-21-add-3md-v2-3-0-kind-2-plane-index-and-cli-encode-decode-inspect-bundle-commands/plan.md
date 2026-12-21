---
change: add-3md-v2-3-0-kind-2-plane-index-and-cli-encode-decode-inspect-bundle-commands
artifact: plan
---

# Plan

## Approach

Implement kind-2 targeted plane scanning (`DocumentPlaneSummary`, `decodePlane`/`decode_plane_by_z`, `planeIndex`/`plane_index`) in Swift and Rust, wire `encode`/`decode`/`inspect`/`bundle` into `Sources/CLI/main.swift`, and update `specs/ThreeMD/ThreeMD.spec.md` and `specs/ThreeMDCLI/ThreeMDCLI.spec.md` to 100% export coverage.

## Out of scope

- Release tagging or Homebrew tap automation (deferred until v2.3.0 merge).

## Steps

1. Add Swift & Rust kind-2 targeted plane index and single-plane decode APIs + tests.
2. Add `threemd encode`, `decode`, `inspect`, and `bundle` CLI subcommands.
3. Update `ThreeMD.spec.md` and `ThreeMDCLI.spec.md` and verify `swift test`, `cargo test`, `swift-format`, `cargo clippy`, and `specsync check --strict`.

## Risks

- None; backwards-compatible with all existing v1 kind-2 `.3mdb` containers.

## Constraints consulted

- 100% SpecSync export coverage (`342/342` exports, `56/56` files).
