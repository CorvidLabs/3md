---
change: stabilize-viewer-canvas-resizing-and-webgl-context-recovery
artifact: plan
---

# Plan

## Approach

Stabilize the WebGL/Slice viewer canvas under resizing and context loss by
coalescing observer-driven drawing, isolating the canvas intrinsic size from
layout, rendering a viewport-sized bitmap over a virtual scroll surface, and
latching context loss so application state survives and only the GPU resources
rebuild. Follow-up repairs covered the startup failure/event gap and the Linux
Slice gesture failures, each verified on the platform where it failed.

## Out of scope

- Format, parser, or serializer changes; the viewer is a consumer of the
  libraries.
- New viewer features beyond resizing, context-loss recovery, and the gesture
  repairs.

## Steps

1. Coalesce observer drawing outside notification delivery and isolate canvas intrinsic size from layout.
2. Render a viewport-sized Slice bitmap over a virtual scroll surface, preserving coordinates and sharp glyphs.
3. Latch context loss, preserve application state and rebuild only after restoration.
4. Verify regressions and the repository gate, publish a feature PR, then import its tested commit in a site follow-up PR.

5. Repair the startup failure/event gap and partial-resource initialization under the existing loss-suspension contract; verify actual Safari and import the tested follow-up in the site.

6. Reproduce the main Linux Slice gesture failures, synchronize helpers with deferred drawing and the virtual grid, verify repeated and full Linux/macOS suites, and publish a feature CI repair without another site import.

## Risks

- Gesture and resize handling are interaction-sensitive; each repair was
  verified with repeated suites on the affected platform (macOS and Linux CI).
- Context-loss recovery touches GPU resource lifetimes; the latch-and-rebuild
  contract keeps state intact and was tested against real Safari.

## Constraints consulted

- The repository verify lane and its Linux CI job gate every repair.
- The viewer stays a plain web consumer of the published libraries; no format
  behavior changes.
