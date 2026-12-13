---
hi: 1
families: [LIBRARIES]
---

# Libraries

## Intent

I want the published Swift, TypeScript, and Rust libraries to accept the same text documents and the same uncompressed kind-2 files, and I want each install path to name the version that registry or formula actually serves.

I want Sculpt.3md to stay the Mac app beside those libraries, and I want a format change to land in Swift, TypeScript, Rust, and GDScript.

## Criteria

- **LIBRARIES-1**  Swift, TypeScript, and Rust accept the same text documents and the same uncompressed kind-2 files. I can write a file in one and read it in the others.
- **LIBRARIES-2**  The hosted verification lane is Swift, TypeScript, and Rust. It does not install Godot.
- **LIBRARIES-3**  I can add the Swift package from tag v2.2.1.
- **LIBRARIES-4**  npm serves @corvidlabs/threemd 2.2.1 and @corvidlabs/three-md-element 2.2.1.
- **LIBRARIES-5**  crates.io still serves the crate threemd at 2.1.0. The Rust manifest in the GitHub repo reads 2.2.1. I am not told that cargo add installs 2.2.1.
- **LIBRARIES-6**  The Homebrew formula threemd is 2.2.1.
- **LIBRARIES-7**  Sculpt.3md is the Mac app at apps/sculpt. Its package name is Rook. It is not another format parser, and its compact .3mdb is not the upstream binary.
- **LIBRARIES-8**  A format change lands in Swift, TypeScript, Rust, and GDScript.
- **LIBRARIES-9**  I want parse and serialize throughput of the 3md format libraries to improve, measured by a local benchmark loop over the performance-gate inputs. Conformance stays byte-identical; only speed changes. (Leif, pi chat 2026-12-12, chose 'Parse/serialize throughput' as the autoresearch objective.)
- **LIBRARIES-10**  A 10,000-line Markdown file is really tough for an agent to parse and read; a 10,000- or 100,000-line 3md file split across many planes lets an agent export it as JSON or binary and index at e.g. plane 500 and 6,000 to get exactly the context it needs. 3md becomes the standard human+agent file format with SUPER FAST agent access: plane-addressed JSON/binary export at parity across Swift, TypeScript, and Rust, plus public speed benchmarks telling that story. (Leif, pi chat 2026-12-13, verbatim concern + answers: 'Public speed benchmarks' first, JSON 'All three at parity'.)
- **LIBRARIES-11**  I want our tools (HI, SpecSync, Chough) and the markdown files we deal with to have a setting to enable markdown or 3MD; agent-generated files like specs maybe should just be 3MD. But I don't want to force people to use 3MD when they don't know it, and I want to be 100% sure it makes sense and is not littering — humans must still be able to read it, because a markdown README won't render a .3md file as nicely. (Leif, pi chat 2026-12-13, verbatim concern.)
- **LIBRARIES-12**  The 2.2.2 Rust throughput wins reach the Swift and TypeScript libraries through committed performance harnesses: same perf-gate inputs, behavior byte-identical, every kept win proven by a same-window balanced A/B, and the full test suites green. (Leif, pi chat 2026-12-13: 'yes' to scoping LIBRARIES-8 parity starting with the Swift parser; 'I want you to continue ... test and are 95% confident'; 'make a quest line for this ... drive it with Chough ... cycle through intent to accept and then archive ... every change to archive too.')
