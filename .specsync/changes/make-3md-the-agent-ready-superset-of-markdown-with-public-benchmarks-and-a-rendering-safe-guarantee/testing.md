---
change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
artifact: testing
---

# Testing

- The generator asserts SHA-256 of every input it produces; regenerating twice
  yields byte-identical files (established bench discipline, reused not reinvented).
- The harness is run twice on the recording machine; the committed evidence reports
  both runs and the observed jitter band, so a reader can see the noise floor
  rather than a single lucky number.
- Plane-selection correctness: the harness's selection step verifies the extracted
  plane's label and body against the generator's known content (the benchmark would
  fail rather than report a fast wrong answer).
- Rendering-safety evidence is a captured artifact, not an assertion: the actual
  plain-markdown rendering of a committed 3md document is committed verbatim with
  the renderer and version named, so any reader can reproduce or dispute it.
- The full repository verify lane (lint, build, Swift, js, rust, interchange,
  element-bundle, editor) passes on the final head; `specsync check` with strict
  contract coverage passes.
- No conformance fixture, interchange vector, grammar rule, or library test is
  modified by this change; the test suites must pass unmodified.
