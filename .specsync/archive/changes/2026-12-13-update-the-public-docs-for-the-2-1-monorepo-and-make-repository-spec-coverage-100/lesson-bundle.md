# Lesson bundle: update-the-public-docs-for-the-2-1-monorepo-and-make-repository-spec-coverage-100

Material for folding this change's lessons into each affected module's lesson file.
Synthesise from what actually happened below; do not restate the change description.

## What this change was

- **Title**: Update the public docs for the 2.1 monorepo and make repository spec coverage 100%.
- **Kind**: Feature
- **Specs**: ThreeMD
- **Paths**: README.md, CONTRIBUTING.md, ROADMAP.md, AGENTS.md, CHANGELOG.md, js/README.md, element/README.md, docs/RELEASE-2.1.0.md, docs.3md, web/docs.3md, .atlasignore, .github/workflows/pages.yml, apps/sculpt/specs/RookSculpture/RookSculpture.spec.md, apps/sculpt/pathmap/SculptSources.spec.md, hi/, INTENT.md
- **Acceptance**: The README leads with ThreeMD 2.1.0, the text file, and binary, and it names Kind 1 as deprecated. It shows Sculpt.3md nested at apps/sculpt with package name Rook, building against this checkout. Install docs say npm @corvidlabs/threemd 2.1.0 and crates.io threemd 2.1.0 are published. Contributor docs still require format changes in Swift, TypeScript, and Rust, and they do not call the app a fourth parser. fledge atlas at the repo root reports 100% implementation coverage. specsync check at the repo root stays 55/55. specsync check in apps/sculpt reports 94/94. Historical release receipts are not rewritten into a claim that Sculpt compact .3mdb is the upstream standard. The root canonical spec for this change is ThreeMD only. The Linux shim stays on the app spec as REQ-RookSculpture-046 and is not a root format spec.

## Evidence

- Verification commit: `15fd950bd254013eacc0a81625a628d0417fb4ba`
- Base commit: `e2eada6648eb8d66899274641574c6e6ec42c49a`
- Verified by: `specsync check --spec ThreeMD`

## From the change's context.md

# Context

The public spec coverage badge is Atlas, rendered by the pages workflow from the repository root. After Sculpt.3md landed, that count fell to 32%. Root `specsync check` stayed 55/55 because its source dirs are only the format libraries. Sculpt's own check was 93/94 because `Sources/CLzfse/shim.h` was not listed. Atlas matches spec paths exactly from the repository root, and the Rook specs list paths from `apps/sculpt`.

The denominator also counted the app's tests, docs, package manifest, and two interchange harnesses. `.atlasignore` is root-anchored, so the existing exclusions for `Tests/`, `docs/`, `Package.swift`, `scripts/`, and `Examples/` did not apply inside `apps/sculpt` or to `js/scripts/` and `rust/examples/`.

Hi for this change is `hi/docs.md` and `hi/coverage.md`. App intent stays in `apps/sculpt/hi/`. Do not treat compact `.3mdb` as an upstream ThreeMD standard. Do not rewrite historical adoption receipts. Do not edit the in-progress Godot work on the primary checkout. The corrected definition is approved as `user:0xLeif` on 2026-10-08. The root canonical spec is ThreeMD only. The shim contract stays on the app spec as `REQ-RookSculpture-046` because `REQ-RookSculpture-043` is already the native insertion budget. Closing approval has not been recorded.

## From the change's testing.md

# Testing

## Requirement evidence

| ID | Canonical | Evidence |
| --- | --- | --- |
| REQ-ThreeMD-044 | REQ-ThreeMD-044 | README.md leads with ThreeMD 2.1.0, the text file, binary, and Kind 1 as deprecated. js/README.md, element/README.md, CHANGELOG.md, and docs/RELEASE-2.1.0.md say the registries serve 2.1.0. On 2026-10-08, `npm view @corvidlabs/threemd version` and `npm view @corvidlabs/three-md-element version` returned 2.1.0, and crates.io `threemd` max_version was 2.1.0. |
| REQ-ThreeMD-045 | REQ-ThreeMD-045 | README.md, CONTRIBUTING.md, AGENTS.md, and ROADMAP.md name Sculpt.3md at apps/sculpt, package name Rook, building against this checkout. They keep Swift, TypeScript, and Rust as the three parsers. They do not call the app a fourth parser, and they do not call compact `.3mdb` the upstream binary standard. |

- `hi check` at the repository root reports no problems.
- `specsync check` at the repository root stays 55/55 and 21172/21172.
- `specsync check` in `apps/sculpt` reports 94/94 and 25536/25536.
- `fledge atlas . --json` reports `coverage_pct` 100 and zero orphan files.
- `bun scripts/build-docs-3md.mjs` regenerates both docs bundles from the edited Markdown.
- No parser, fixture, or package-dependency change. The 2.0 portable interchange goldens are not regenerated.

## Where these lessons go

- `specs/ThreeMD/context.md`
