---
change: add-gdscript-as-a-fourth-supported-threemd-language-a-godot-4-addon-that-parses-serializes-stores-composes-and-edits
artifact: plan
---

# Plan

## Approach

Add GDScript as the fourth supported ThreeMD language: a Godot 4.7 addon at
`gdscript/` that parses, serializes, stores, composes and edits 3md documents,
with the numeric core built first because Godot's float parser is not correctly
rounded and its strings are UTF-32. Shipped as PR #77.

## Out of scope

The grammar, envelope, and profile stay as they are. Sculpt is out of scope.
`element/dist` is not rebuilt. No publish, tag, or merge inside the change.

## Steps

1. Numeric core and NFC, because Godot's float parser is not correctly rounded and its strings are UTF-32.
2. Text parser and serializer, checked against `conformance/*.json`.
3. Kind 1 container, then kind 2 structured payload, checked against `conformance/structured/manifest.json`.
4. Composition, editing, and the file resolver, checked against the extension fixtures.
5. Game helper, planes-as-layers example, README, and the `fledge` task.
6. Interchange adapter. Protocol stays `3md-interchange-1`. Pair count goes from 9 to 16.
7. Trust verify. No publish, tag, or merge in this change.

The grammar, envelope, and profile stay as they are. Sculpt is out of scope. `element/dist` is not rebuilt.

## Risks

- Godot's float parsing and UTF-32 strings diverge from the other runtimes; the
  numeric core and NFC land first and every stage is checked against the shared
  conformance fixtures.
- The interchange pair count grows from 9 to 16; the protocol stays
  `3md-interchange-1` and the adapters run under the extension fixtures.

## Constraints consulted

- `conformance/*.json`, `conformance/structured/manifest.json`, and the
  extension fixtures are the acceptance source for each stage.
- The Trust verify gate runs before completion; the hosted verify lane does not
  install Godot, so the addon stays a local check (AGENTS.md).
