---
change: update-the-public-docs-for-the-2-1-monorepo-and-make-repository-spec-coverage-100
artifact: plan
---

# Plan

## Approach

Bring the public documentation and the repository's spec coverage to 100% for
the 2.1 monorepo: keep the root SpecSync contract on the format libraries, add
the nested-app spec shim so Atlas sees `apps/sculpt/Sources`, teach the ignore
rules the monorepo's non-library paths, and regenerate the published docs while
widening the pages workflow so coverage-input changes republish the badge.

## Out of scope

- Format, grammar, or library API changes; documentation and spec coverage only.
- The nested app's own behavioral contract (its specs stay the contract).

## Steps

1. Capture hi for the docs and for 100% implementation coverage before adding specs.
2. Keep root SpecSync on the format libraries. Add the Linux shim to RookSculpture.
3. Teach `.atlasignore` the same exclusions for the nested app, docs, tests, manifests, and interchange harnesses.
4. Add `apps/sculpt/pathmap/SculptSources.spec.md` so Atlas at the repository root can see `apps/sculpt/Sources`. The Rook specs stay the behavioral contract and keep paths relative to `apps/sculpt`.
5. Update the public docs and regenerate `docs.3md` and `web/docs.3md`. Widen the pages workflow so a coverage-input change republishes the badge.
6. The corrected definition is recorded as `user:0xLeif` on 2026-10-08. The root canonical spec is ThreeMD only. The Linux shim stays on the app spec as `REQ-RookSculpture-046`. Closing approval is still open. Do not self-approve it.

## Risks

- Coverage claims are only as honest as the specs: every added spec maps to real
  sources, and `specsync check --strict` with 100% coverage gates the result.
- The pages workflow change republishes badges; a wrong trigger would publish
  stale numbers, so the workflow change is scoped to coverage-input paths.

## Constraints consulted

- The root SpecSync contract stays on the format libraries (hi capture of the
  change).
- `specsync check --strict` must pass with 100% file and LOC coverage.
