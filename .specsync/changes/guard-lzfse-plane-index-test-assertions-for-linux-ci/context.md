---
change: guard-lzfse-plane-index-test-assertions-for-linux-ci
artifact: context
---

# Context

## Problem

`DocumentStoragePlaneIndexTests.swift` encoded `.lzfse` unconditionally, causing Linux CI (where Apple `Compression` is unavailable) to throw `compressionUnavailable(lzfse)`.

## Goal

Guard `.lzfse` test cases with `#if canImport(Compression)` so Linux CI passes while macOS continues testing `.lzfse`.

## Non-goals

- Changing library behavior or spec text.
