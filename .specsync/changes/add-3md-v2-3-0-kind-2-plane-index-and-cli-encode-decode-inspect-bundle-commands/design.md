---
change: add-3md-v2-3-0-kind-2-plane-index-and-cli-encode-decode-inspect-bundle-commands
artifact: design
---

# Design

Kind-2 structured payloads encode length-prefixed `Var` spans for each plane's attributes and body. `PlaneScanner` (Swift) and `structured::decode_plane_by_z` / `plane_index` (Rust) skip non-matching plane spans without UTF-8 decoding or string allocation, giving sub-millisecond single-plane fetches while remaining 100% compatible with existing v1 kind-2 `.3mdb` files.
