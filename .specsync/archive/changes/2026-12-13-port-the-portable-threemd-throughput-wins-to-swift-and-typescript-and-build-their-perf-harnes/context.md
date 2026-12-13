---
change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
artifact: context
---

# Context

The 2.2.2 Rust throughput loop (LIBRARIES-9, PRs #102 and #106) took Rust from
37.1 to 116.5 MiB/s parse and 22.1 to 104.8 MiB/s encode on the committed
perf-gate inputs. Swift and TypeScript stayed the 2.1.0 library. The 2.2.2
notes say so; this change is the parity follow-up Leif approved on
2026-12-13 ("yes" to starting with profiling the Swift parser).

Measured Swift baseline (scripts/bench/swift, 7 samples, perf-gate inputs):
legacy_parse 51.4, kind2_decode 687.3, text_encode 23.2, kind2_encode
1250.6 MiB/s. The sampling profile shows text_encode dominated by
DocumentStorageValidation.canonicalData re-parsing the whole source for
validation (31% of samples), Parser.parseBody materializing lines with
Collection.split (~8%), and heavy array allocation churn. The kind2 paths are
already respectable; the text paths are where the Rust loop's wins port.
