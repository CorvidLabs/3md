---
change: add-3md-v2-3-0-kind-2-plane-index-and-cli-encode-decode-inspect-bundle-commands
artifact: requirements
---

# Requirements

- Targeted single-plane decode (`decodePlane` in Swift, `decode_plane_by_z` in Rust) and plane index (`planeIndex` / `plane_index`) skip non-matching kind-2 plane bodies/attributes while preserving full decode parity and checksum validation.
- `threemd` CLI provides `encode`, `decode [--plane <z>]`, `inspect [--json]`, and `bundle [--json]`.
