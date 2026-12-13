---
id: make-the-repository-verify-lane-reproducible-on-a-current-machine-rebuild-the-stale-web-bundle-asset-with-the-installed
state: verifying
type: bug_fix
base_commit: 6e8f04b4641c5c13be60d7653a89cb4722076df9
---

# Make the repository verify lane reproducible on a current machine: rebuild the stale web bundle asset with the installed Bun (Leif approved committing this bundle artifact) and correct the js Unicode-skew test's runtime-conditional premise so it asserts the library's pinned unicode-normalization behavior instead of branching on the runtime's Unicode version

## Intent

Make the repository verify lane reproducible on a current machine: rebuild the stale web bundle asset with the installed Bun (Leif approved committing this bundle artifact) and correct the js Unicode-skew test's runtime-conditional premise so it asserts the library's pinned unicode-normalization behavior instead of branching on the runtime's Unicode version

## Affected Canonical Specs

- None

## Acceptance Criteria

- On a machine with the installed Bun 1.3.14, the full verify lane (lint, build, Swift tests, js, rust, interchange, element-bundle, editor) completes green: the js suite passes with the Unicode-skew test asserting the pinned dependency's behavior, and the element-bundle drift check passes against the refreshed committed asset. No conformance fixture, library behavior, or API changes.

## No-spec Rationale

The fix changes no format behavior, public API, or library contract: it refreshes a generated bundle artifact to match its unchanged source and corrects a test expectation whose runtime-version conditional mis-models where the NFC behavior comes from (the pinned dependency, not the runtime). Both failures are environment drift documented in PR #102; js/, web/ and element/ are otherwise untouched.
