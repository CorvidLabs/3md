# Lesson bundle: stabilize-viewer-canvas-resizing-and-webgl-context-recovery

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Stabilize viewer canvas resizing and WebGL context recovery
- **Kind**: Feature
- **Specs**: ThreeMDViewer
- **Paths**: web/viewer.html, uitests/viewer.spec.mjs, specs/ThreeMDViewer, docs/evidence/viewer-context
- **Acceptance**: Resize notifications defer and coalesce redraws without ResizeObserver errors; Slice Fit and 16x scrolling/editing keep a bounded visible bitmap; real WebGL loss pauses GPU work until restoration, then restores geometry and the preserved camera/source/slice; site imports the exact tested revision.

## Evidence

- Verification commit: `dd71cf800f47e91e1c613e21a0660a45471741e7`
- Base commit: `fc4944c134a8f351f3073bf4febcdebb87df2f81`
- Verified by: `specsync check --spec ThreeMDViewer`

## From the change's context.md

# Context

Leif reported repeated WebGL context loss and ResizeObserver undelivered notifications after the viewer/site adoption. Direct resize callbacks mutate the observed layout; lost contexts are retried on every draw. Slice zoom currently allocates the complete enlarged grid (3840 squared in a modest viewport). This repair is confined to browser drawables and scheduling. Native camera mathematics, editing semantics, parser/storage and trust policies remain unchanged.

PR95 and site PR528 merged. Leif's continued Safari failure report keeps this approved repair active. The startup path failed to latch null/already-lost contexts before event delivery; resource creation also lacked null guards. The follow-up covers that same loss-suspension/restoration requirement, with actual Safari and deterministic startup/resource regressions. No new camera, loader, format or trust-policy scope is added.

PR96 and site PR529 merged. Leif reported failed main CI. Linux run 38090326009 missed a synthetic first touch edit and intermittently targeted the wrong cell in CRLF coverage. The approved deferred drawing/virtual-surface implementation needs matching gesture-test readiness: wait for rendered grid metadata and queued frames, then use the full scroll surface for cell coordinates. This follow-up changes test helpers only, with unchanged edit/Undo assertions and runtime bytes.

## From the change's testing.md

# Testing

Exercise Fit/16x, scroll and selected-cell painting/undo; rapid Slice/Cubes and phone/desktop transitions; assert bounded bitmap dimensions and no ResizeObserver errors. Force a genuine loss via WEBGL_lose_context, issue repeated redraws and resize/view changes, restore and assert one initialization, valid WebGL drawing, unchanged source/camera/slice. Keep existing camera/projection and mesh reuse regressions. Browser visual QA uses an isolated tab, preserving user drafts.

## Requirement evidence

| ID | Canonical | Evidence |
| --- | --- | --- |
| REQ-ThreeMDViewer-004 | REQ-ThreeMDViewer-004 | uitests/viewer.spec.mjs genuine loss/restoration, bounded high-zoom scrolled-cell edit/undo and existing drawable/camera/picking tests: initially 234 passed; expanded complete suite 242 passed with no skips or retries. Actual source hashes, bitmap measurements, Trust and provenance limits are recorded in docs/evidence/viewer-context/README.md. |

## Expanded viewer coverage

The viewer suite now visits all 293 text examples across 48 axes through Cubes, Slice and Preview, opens all four binary samples through file input, retains embedded entries, and verifies four linked local-folder drafts. Desktop and phone boundary cases cover empty/single cells, 64-cell skinny grids, 4000/4096 occupied cells, 64/65 grid edges, 256/257 planes and the 1.5 MiB source limit. Unsupported Slice grids explain their refusal while preserving source and Preview. Details and actual live GitHub-folder/binary observations are in `docs/evidence/viewer-context/README.md`.

Safari follow-up: reproduce null/already-lost startup contexts before loss-event delivery, 256 redraws, safe null resource creation, and genuine early loss/restoration. Verify actual Safari alongside Playwright; record the independent native observations and the unresolved hardware cause honestly.

2026-10-10 Safari follow-up verification: complete Chromium/WebKit suite 256 passed without retries or skips (2 workers, 2.8 minutes), followed by the additional genuine early-loss test passing in both engines (2 checks). Native Safari 26.5.2 independently held at one context request while lost, retained Slice erase/Undo, and rebuilt exactly once after restoration. See docs/evidence/viewer-context/README.md for the proof boundaries.

## Linux CI gesture readiness

Main UI runs 38086816399 and 38090326009 exposed synthetic Slice gestures measuring stale/empty metadata or using clipped bitmap bounds before queued drawing. Wait for rendered ARIA grid dimensions and two animation frames, then measure cell centers on the full virtual scroll surface in one browser evaluation. Keep the existing exact source, CRLF/download, Undo/history, cancellation, touch navigation and phone assertions; do not add retries or relax expectations.

On Ubuntu Noble ARM64 with Playwright 1.61.1, the unmodified main helper failed 2 of 30 focused Chromium checks. The repaired helper passed 90 repeated checks with two workers and no retries. The full macOS Chromium/WebKit suite passed 258 checks in 2.6 minutes with two workers and no retries or skips. Full suite receipts are recorded in docs/evidence/viewer-context/README.md; exact-head hosted CI is reported on the follow-up PR. Local ARM64 Docker is not the hosted x86_64 runner.

Full Linux Chromium/WebKit verification passed 250 checks in 6.5 minutes with two workers and no retries; the eight existing CI image-snapshot skips remain unchanged. Playwright 1.61.1 ran in the official Ubuntu Noble ARM64 container with CI=1. The complete macOS suite passed all 258 checks in 2.6 minutes without retries or skips. All 293 catalog documents across 48 axes, local binary/composition/folder inputs, source/history and desktop/phone boundaries remain covered.

## Where these lessons go

- `specs/ThreeMDViewer/context.md`
