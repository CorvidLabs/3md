# Public agent-access benchmark (REQ-ThreeMD-048)

Measures the agent story from `hi/libraries.md` LIBRARIES-10 on one pinned
corpus and reports honest per-language numbers.

## Run it

```sh
scripts/bench/public/run-all.sh            # all three languages, 5 samples each
scripts/bench/public/run-all.sh --samples 7
```

One command: it regenerates the pinned corpus when missing (the generator
asserts SHA-256 and byte size before writing), builds each measurement program
with its stock toolchain, and prints `METRIC` lines per language.

## The corpus

`agent-corpus-8000.3md`: 8,000 planes, 64,011 lines, ~2.7 MB — the
"index at 500 and 6,000" shape. Generated deterministically by
`scripts/bench/generate-agent-corpus.mjs` (Node; pinned SHA-256
`039ee11e…fda9`).

## The metrics

| Metric | Meaning |
| --- | --- |
| `<lang>_text_parse_MiB_s` | Parse the full document text (`Parser` / `parse` / `storage::decode`) |
| `<lang>_kind2_decode_MiB_s` | Decode the kind-2 binary container |
| `<lang>_text_encode_MiB_s` | Serialize the document to canonical text |
| `<lang>_kind2_encode_MiB_s` | Encode the kind-2 binary container |
| `<lang>_plane_select_ms` | Obtain plane z=500 from an already-decoded document (selection alone) |
| `<lang>_plane_select_total_ms` | Decode the whole document and obtain plane z=500 (the current public API's cost for one plane) |

Plane selection through the existing public API means loading the document and
scanning its planes; the dedicated partial-read API is the follow-up change
this benchmark motivates. The numbers say how urgent that is.

## Honesty rules

- Stock release profiles; no machine-specific tuning beyond warm-up plus
  median-of-samples sampling, which every program does identically.
- Slower languages are reported as measured. No normalization across languages.
- Evidence runs (dates, hardware, toolchain versions, both runs' numbers) are
  committed under `docs/evidence/agent-speed-3md/`.
