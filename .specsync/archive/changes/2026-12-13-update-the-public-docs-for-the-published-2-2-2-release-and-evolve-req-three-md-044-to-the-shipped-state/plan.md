---
change: update-the-public-docs-for-the-published-2-2-2-release-and-evolve-req-three-md-044-to-the-shipped-state
artifact: plan
---

# Plan

## Approach

Follow the 2.2.1 pattern's second half: after the 2.2.2 release ships (PR #107, tag v2.2.2, npm and crates.io at 2.2.2), update the public docs to describe the published state and evolve REQ-ThreeMD-044 to match, then regenerate docs.3md/web/docs.3md from the .md sources.

## Out of scope

Any API, format, or behavior change; the Swift/TypeScript libraries are unchanged. The Homebrew formula version is not asserted as shipped — its sync workflow needs the TAP_GITHUB_TOKEN secret and stays pending; the docs say so.

## Steps

1. Update README.md, js/README.md, element/README.md, ROADMAP.md, and docs/MIGRATION-2.1.md to the published 2.2.2 state.
2. Evolve REQ-ThreeMD-044 (MODIFIED delta) to the published-state prose.
3. Regenerate docs.3md and web/docs.3md with scripts/build-docs-3md.mjs.
4. specsync check --strict --force --require-coverage 100, then ship and PR.

## Risks

The docs must not claim the Homebrew formula is 2.2.2 while the tap sync lacks its secret — the text states the pending state explicitly instead.

## Constraints consulted

The 2.2.1 docs-update precedent (commit 4e718b4) and REQ-ThreeMD-044's SHALL list; the generated docs.3md must be regenerated, not hand-edited.

