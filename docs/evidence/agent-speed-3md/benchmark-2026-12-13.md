# Agent-access benchmark evidence (REQ-ThreeMD-048)

Two full runs of `scripts/bench/public/run-all.sh --samples 5` on the recording
machine, reported as measured. Numbers are per-language and honest; slower
languages are not normalized away.

## Recording conditions

- Date: 2026-12-13, ~10:21 and ~10:26 MST
- Machine: Mac Studio (Mac17,15), Apple M5 Ultra, macOS 27.2
- Load average during the runs: 14–19 (background daemons; not controlled)
- Toolchains: Node v26.13.1 · rustc/cargo 1.100.1 (Homebrew, stock release
  profile) · Apple Swift 6.4.2 (release profile)
- Code: repository commit `e94b7f6` (harness) on branch
  `feat/agent-ready-superset`
- Corpus: `agent-corpus-8000.3md`, 2,662,510 bytes, 8,000 planes, 64,011 lines,
  SHA-256 `039ee11e38688fc954abbfbf8c37dddb70d8889a19bd77734cd629ae4a58fda9`
  (generator `scripts/bench/generate-agent-corpus.mjs` asserts this pin)

## Measured numbers

Both runs' medians (5 samples each, per-language programs; MiB/s of canonical
text processed):

| Metric | Run 1 | Run 2 | Spread |
| --- | --- | --- | --- |
| `ts_text_parse_MiB_s` | 87.15 | 83.77 | 3.9% |
| `ts_kind2_decode_MiB_s` | 279.8 | 276.1 | 1.3% |
| `ts_text_encode_MiB_s` | 21.21 | 20.52 | 3.3% |
| `ts_kind2_encode_MiB_s` | 183.1 | 182.8 | 0.2% |
| `ts_plane_select_ms` | 0.0093 | 0.0113 | 17.7% |
| `ts_plane_select_total_ms` | 28.61 | 29.14 | 1.8% |
| `rust_text_parse_MiB_s` | 568.0 | 567.4 | 0.1% |
| `rust_kind2_decode_MiB_s` | 704.3 | 676.9 | 3.9% |
| `rust_text_encode_MiB_s` | 452.7 | 344.1 | 24.0% |
| `rust_kind2_encode_MiB_s` | 850.5 | 764.2 | 10.1% |
| `rust_plane_select_ms` | 0.0011 | 0.0009 | 18.2% |
| `rust_plane_select_total_ms` | 3.612 | 3.868 | 6.6% |
| `swift_text_parse_MiB_s` | 37.41 | 37.79 | 1.0% |
| `swift_kind2_decode_MiB_s` | 462.9 | 467.9 | 1.0% |
| `swift_text_encode_MiB_s` | 15.85 | 15.91 | 0.4% |
| `swift_kind2_encode_MiB_s` | 1014 | 1026 | 1.2% |
| `swift_plane_select_ms` | 0.0012 | 0.0013 | 7.7% |
| `swift_plane_select_total_ms` | 68.72 | 67.59 | 1.6% |

`plane_select_ms` is a sub-microsecond-scale measurement; its relative spread is
timer-granularity noise and it should be read as "~1–11 µs", not as a precise
ratio. `rust_text_encode` moved 24% between runs under the recorded background
load; the honest reading is "hundreds of MiB/s", and the range is printed rather
than hidden.

## What the numbers say

- Whole-document load is fast everywhere and fastest in Rust: text parse
  568 MiB/s, binary decode 677–704 MiB/s.
- The agent story in one line: **obtaining plane z=500 from the 2.7 MB,
  8,000-plane corpus costs 3.6–3.9 ms end to end in Rust** (decode the whole
  document, then select), ~29 ms in TypeScript, ~68 ms in Swift — and the
  selection step itself is 1–11 µs. A 100,000-plane document scales linearly
  from these measurements, and the follow-up partial-read API removes even the
  whole-document decode.
- Swift's kind-2 encode (≈1000 MiB/s) is the fastest single number in the set;
  Rust leads parse; TypeScript is the portable floor. Each is reported as is.

Reproduce: `scripts/bench/public/run-all.sh --samples 5` (regenerates the
pinned corpus when missing).
