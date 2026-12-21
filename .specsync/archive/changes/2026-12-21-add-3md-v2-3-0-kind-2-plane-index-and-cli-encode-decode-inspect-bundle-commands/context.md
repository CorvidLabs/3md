---
change: add-3md-v2-3-0-kind-2-plane-index-and-cli-encode-decode-inspect-bundle-commands
artifact: context
---

# Context

## Problem

Agents and CLI users working with multi-plane `.3mdb` bundles need fast single-plane random access without decoding every plane body, plus CLI commands to encode, decode, inspect, and bundle `.3mdb` containers.

## Goal

Add targeted kind-2 single-plane partial reads and plane indexing in Swift (`DocumentStoragePlaneIndex.swift`) and Rust (`rust/src/storage.rs`, `rust/src/structured.rs`), plus `threemd encode|decode|inspect|bundle` CLI subcommands.

## Non-goals

- Breaking backwards compatibility with existing v1 kind-2 `.3mdb` files.
