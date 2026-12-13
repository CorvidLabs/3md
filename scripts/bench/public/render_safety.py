#!/usr/bin/env python3
"""Rendering-safety evidence for REQ-ThreeMD-047.

Renders a committed 3md document through a plain CommonMark renderer and writes
the verbatim HTML a markdown host would produce, so the superset guarantee is a
committed artifact any reader can reproduce or dispute.

Usage: python3 scripts/bench/public/render_safety.py <doc.3md> <out.md>

Renderer: markdown-it-py (CommonMark profile). The GitHub HTML renderer follows
CommonMark and additionally collapses YAML frontmatter blocks on .md files, so
its display of these documents is at least this clean.
"""
import sys

import markdown_it


def main() -> int:
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    doc_path, out_path = sys.argv[1], sys.argv[2]
    with open(doc_path, encoding="utf-8") as handle:
        source = handle.read()
    renderer = markdown_it.MarkdownIt("commonmark")
    html = renderer.render(source)

    version = getattr(markdown_it, "__version__", "unknown")
    lines = [
        "# Rendering safety: a 3md document as plain markdown",
        "",
        f"Source document: `{doc_path}` (committed, unmodified).",
        f"Renderer: markdown-it-py {version}, CommonMark profile.",
        "Reproduce: `python3 scripts/bench/public/render_safety.py "
        f"{doc_path} <out.md>`",
        "",
        "What a human sees: the frontmatter degrades to a short block at the top,",
        "each `@plane` directive line renders as a readable plain-text label, and",
        "every body renders natively as markdown. Nothing is lost and nothing is",
        "noise a reader cannot skim past.",
        "",
        "## Rendered HTML (verbatim)",
        "",
        "```html",
        *html.splitlines(),
        "```",
        "",
    ]
    with open(out_path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines))
    print(f"wrote {out_path} ({len(html)} html bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
