---
change: make-the-repository-verify-lane-reproducible-on-a-current-machine-rebuild-the-stale-web-bundle-asset-with-the-installed
artifact: tasks
---

# Tasks

1. Rebuild the web bundle with the installed Bun so the committed
   `web/assets/three-md.js` matches its unchanged source; confirm the drift
   check passes.
2. Correct the js Unicode-skew test: replace the `process.versions.unicode`
   conditional with assertions of the pinned dependency's actual behavior
   (Unicode 16 data), documenting why the runtime version is not the governing
   variable. Confirm the js suite passes.
3. Run the full verify lane end to end; all eight steps green.
4. Open a separate PR (not mixed into #102) for Leif to review and merge.
