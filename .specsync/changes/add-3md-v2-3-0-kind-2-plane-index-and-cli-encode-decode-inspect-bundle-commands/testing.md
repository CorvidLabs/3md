---
change: add-3md-v2-3-0-kind-2-plane-index-and-cli-encode-decode-inspect-bundle-commands
artifact: testing
---

# Testing

## Verification plan

- `swift test` (326/326 passed)
- `swift-format lint --strict --recursive Sources Tests Package.swift` (0 warnings)
- `cargo test --all-targets && cargo test --doc` in `rust/` (all passed)
- `cargo fmt --check && cargo clippy --all-targets -- -D warnings` in `rust/` (0 warnings)
- `specsync check --strict` (4/4 specs passed, 342/342 exports, 56/56 files, 100% coverage)
- CLI end-to-end smoke on `docs.3md` (`encode`, `inspect`, `decode --plane`, `bundle`)
