---
change: update-the-public-docs-for-the-published-2-2-2-release-and-evolve-req-three-md-044-to-the-shipped-state
artifact: requirements
---

# Requirements

### REQUIREMENT DC-01

The public documentation and REQ-ThreeMD-044 in the living tree SHALL describe
the published ThreeMD 2.2.2 state: the tag, the GitHub release, npm and
crates.io serving 2.2.2, and the Homebrew formula's pending tap-secret state.
The generated docs.3md and web/docs.3md SHALL be regenerated from the .md
sources and byte-identical to each other.

Acceptance Criteria:

- The README, the package READMEs, ROADMAP, and the migration note describe
  2.2.2 as published and do not claim the Homebrew formula is 2.2.2.
- REQ-ThreeMD-044's living-tree text matches the MODIFIED delta verbatim.
- `specsync check --strict --force --require-coverage 100` passes.
