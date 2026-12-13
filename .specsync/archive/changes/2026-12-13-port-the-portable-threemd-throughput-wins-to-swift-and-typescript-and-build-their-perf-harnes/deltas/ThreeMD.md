# ThreeMD

## Added

### REQUIREMENT REQ-ThreeMD-050

The Swift and TypeScript libraries SHALL reach the portable performance of the 2.2.2 Rust throughput loop on the committed performance-gate inputs, with no behavior, API, grammar, fixture, or strictness change. Every kept win SHALL be evidenced by a same-window balanced A/B on the committed harness, and each language's full test suite and the interchange fixtures SHALL pass unchanged. The measured Swift and TypeScript baselines and the shipped numbers SHALL be recorded in the change and its release notes.

Acceptance Criteria:

- The committed Swift harness reports text_encode above 100 MiB/s and legacy_parse above 150 MiB/s on the performance-gate inputs.
- The committed TypeScript harness reports improvement over its baseline on legacy_parse and text_encode.
- All language test suites and the interchange fixtures pass unchanged.
