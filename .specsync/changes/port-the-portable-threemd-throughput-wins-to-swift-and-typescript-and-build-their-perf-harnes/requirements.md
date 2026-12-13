---
change: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
artifact: requirements
---

# Requirements

### REQUIREMENT PT-01

The Swift and TypeScript libraries SHALL gain the portable throughput wins of
the 2.2.2 Rust loop with no behavior, API, grammar, fixture, or strictness
change: every existing conformance, interchange, and storage test passes
unchanged, and each kept win clears the harness noise floor in a same-window
balanced A/B.

Acceptance Criteria:

- The committed Swift harness reports text_encode above 100 MiB/s and
  legacy_parse above 150 MiB/s on the perf-gate inputs.
- The committed TypeScript harness reports improvement over its baseline on
  legacy_parse and text_encode.
- All language test suites and the interchange fixtures pass unchanged.
