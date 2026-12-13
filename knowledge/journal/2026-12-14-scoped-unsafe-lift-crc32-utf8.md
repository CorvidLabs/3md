---
date: 2026-12-14
topic: policy
---

# Scoped unsafe lift: hardware CRC32 + validated fast UTF-8 (LIBRARIES-9)

Leif's typed decision, asked directly at a gate (pi chat, 2026-12-14):

> Question: "The only remaining path to a ~+2%+ keep (confidence >= 0.95) is
> lifting `#![forbid(unsafe_code)]` in rust/src/lib.rs, scoped to the two
> blocked hot paths. How do you want to proceed?"
> Answer: "Scoped lift: CRC32 + UTF-8 (Recommended)" — replace the blanket
> forbid with targeted `unsafe {}` blocks: AArch64 __crc32d in
> checksum::update (with slicing-by-16 fallback elsewhere) and a validated
> fast UTF-8 entry in structured.rs. Full test suite must stay green; the
> unsafe stays confined to two named functions with safety comments.

Implementation discipline: the crate keeps `#![deny(unsafe_code)]` so any NEW
unsafe outside the scoped, `#[allow(unsafe_code)]`-marked functions is a
compile error. The ASCII UTF-8 fast path uses `from_utf8_unchecked` only
after `[u8]::is_ascii()` proves validity; everything non-ASCII still goes
through std's validator. The CRC path is guarded by runtime feature
detection with the software tables as fallback, and the repo's bytewise-
reference tests (10k rounds, every alignment, all lane lengths) gate it.
