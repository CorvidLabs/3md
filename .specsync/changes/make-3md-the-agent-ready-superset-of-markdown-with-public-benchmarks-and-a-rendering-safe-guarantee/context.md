---
change: make-3md-the-agent-ready-superset-of-markdown-with-public-benchmarks-and-a-rendering-safe-guarantee
artifact: context
---

# Context

Leif's stated vision (pi chat, 2026-12-13, captured as criteria LIBRARIES-10 and
LIBRARIES-11 in hi/libraries.md): 3md should become the standard human+agent file
format. A 10,000-line markdown file is difficult for an agent to parse and read; a
10,000- or 100,000-line 3md file split across planes lets an agent export as JSON or
binary and index into it (for example planes 500 and 6,000) to get exactly the
context it needs.

Two facts shape the design:

1. The speed engine exists. The Rust library (PR #102, merged 2026-12-13) parses text
   at ~1.7 GiB/s and decodes binary kind-2 at ~1.5 GiB/s on the committed
   performance-gate inputs. Swift and TypeScript implement the same format but are
   not tuned to that level. Nothing public tells this story with reproducible numbers.
2. The rendering concern is real but solvable without a second format. A 3md text
   document is markdown plus a frontmatter magic marker plus `@plane` directive
   lines; a plain markdown renderer shows the frontmatter as a short block, shows
   each `@plane` line as a readable label, and renders every body natively. The
   friction is the `.3md` extension (hosted forges do not render it), not the
   syntax. The resolution: format identity is the frontmatter magic marker, never
   the file extension, and a 3md text document is always valid, human-renderable
   markdown. Structure is additive; nothing is littered because there is no
   separate format to litter with.

Leif's constraints, verbatim in substance: do not force people to use 3md when they
do not know it; agent-generated files (specs and similar) are good candidates for 3md
structure; humans must always be able to read the result, because a markdown README
won't render a `.3md` file as nicely as markdown. Chosen first build: public speed
benchmarks. Chosen JSON surface owner (for the follow-up change): all three
languages at parity.

Out of scope here (separate future changes): the plane-addressed JSON/binary export
API itself, and per-tool settings in HI/SpecSync/Chough to emit 3md-structured files.
This change lays the normative guarantee and the measured public story they stand on.
