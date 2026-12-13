# ThreeMD

## MODIFIED

### REQUIREMENT REQ-ThreeMD-044

The public docs SHALL describe ThreeMD 2.2.2 as the current library, with the text file and binary named as the two saves, and SHALL name Kind 1 as deprecated. They SHALL say tag `v2.2.2` is `33f04d0` and the GitHub release is published. They SHALL say npm serves `@corvidlabs/threemd` and `@corvidlabs/three-md-element` at 2.2.2 and crates.io serves `threemd` 2.2.2. They SHALL say the Homebrew formula update awaits the tap secret and the cargo-publish workflow awaits its token. They SHALL describe the Rust throughput release (3.1x parse, 4.7x encode vs 2.2.1) and the scoped unsafe policy.

Acceptance Criteria:

- The README leads with ThreeMD 2.2.2, the text file, binary, and Kind 1 as deprecated, and says tag `v2.2.2` and the GitHub release are published.
- Install docs say npm `@corvidlabs/threemd` 2.2.2 is published, crates.io `threemd` 2.2.2 is published, the Homebrew formula sync awaits its secret, and Swift `from: "2.2.2"` resolves from tag `v2.2.2`.
- docs.3md and web/docs.3md are byte-identical and regenerated from the .md sources.
