---
id: 2026-12-13-autoresearch-optimize-parse-serialize-throughput-of-the-rust
title: "Autoresearch: optimize parse/serialize throughput of the Rust…"
type: journal
tags: [chough/journal, chough/shipped]
date: 2026-12-13
time: 2026-12-13T17:59:56Z
kind: shipped
links:
  - .chough/archive/sessions/2026-12-12-autoresearch-perf.md
  - .specsync/archive/changes/2026-12-13-remove-the-absolute-storage-size-ceilings-so-a-1-gb-5-gb-or-any-document-the-process-can-hold-is-parsed-and-saved-in/
record: .chough/archive/sessions/2026-12-12-autoresearch-perf.md
actor:
  - terminal: t1vm
---
# Autoresearch: optimize parse/serialize throughput of the Rust…

Autoresearch: optimize parse/serialize throughput of the Rust threemd library, measured by a local benchmark harness against the perf-gate inputs (synthetic-2000, sculpt-4096, Examples corpus). Criteria: faster kind2/legacy parse and text/kind2 encode without changing format behavior.

Why: 0xLeif decided "Scope approval (archive sweep) of the merged ceilings change remove-the-absolute-storage-size-ceilings-so-a-1-gb-5-gb-or-any-document-the-process-can-hold-is-parsed-and-saved-in (PR #73)": "you need to finish the chough stages and archive it and also archive the spec-sync changes too" (pi chat 01a26b65-77ba-7294-bee8-bbb1fe537106, 2026-12-13T17:42 MST); recorded by Qwen4-35B-A3B-oQ6e-mtp via pi; a relayed claim, not authenticated; ran specsync change approve…

Read more: [the story](../../.chough/archive/sessions/2026-12-12-autoresearch-perf.md) · [the archived change](../../.specsync/archive/changes/2026-12-13-remove-the-absolute-storage-size-ceilings-so-a-1-gb-5-gb-or-any-document-the-process-can-hold-is-parsed-and-saved-in/)
