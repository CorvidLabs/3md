---
id: port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes
state: verifying
type: feature
base_commit: 40afa6265b77e36098ff98718d9ac0749b6ad397
---

# Port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes

## Intent

port-the-portable-threemd-throughput-wins-to-swift-and-typescript-and-build-their-perf-harnes

## Affected Canonical Specs

- `ThreeMD`

## Acceptance Criteria

- The Swift and TypeScript harnesses report on the committed perf-gate inputs: Swift text_encode above 100 MiB/s and legacy_parse above 150 MiB/s; TypeScript improved on its baseline for legacy_parse and text_encode; all three language test suites pass; no conformance, interchange, or format fixture changes; behavior byte-identical

## No-spec Rationale

Not applicable
