# Lesson bundle: guard-lzfse-plane-index-test-assertions-for-linux-ci

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Guard lzfse plane-index test assertions for Linux CI
- **Kind**: BugFix
- **Specs**: ThreeMD
- **Paths**: Tests/ThreeMDTests/DocumentStoragePlaneIndexTests.swift
- **Acceptance**: DocumentStoragePlaneIndexTests passes on both macOS and Linux CI

## Evidence

- Verification commit: `4260252094ca1e2716f6fe4887c7a39c8b8f4866`
- Base commit: `9fbd490caa273f1671cd9b54c5d2e44675a008ba`
- Verified by: `specsync check --spec ThreeMD`

## From the change's context.md

# Context

## Problem

`DocumentStoragePlaneIndexTests.swift` encoded `.lzfse` unconditionally, causing Linux CI (where Apple `Compression` is unavailable) to throw `compressionUnavailable(lzfse)`.

## Goal

Guard `.lzfse` test cases with `#if canImport(Compression)` so Linux CI passes while macOS continues testing `.lzfse`.

## Non-goals

- Changing library behavior or spec text.

## From the change's testing.md

# Testing

## Verification plan

- `swift test --filter DocumentStoragePlaneIndexTests` (4/4 passed on macOS; Linux CI `linux/linux` passed 4m49s on `9fbd490`).

## Where these lessons go

- `specs/ThreeMD/context.md`
