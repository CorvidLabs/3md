# Rendering safety: a 3md document as plain markdown

Source document: `Examples/3md-in-3md.3md` (committed, unmodified).
Renderer: markdown-it-py 4.3.0, CommonMark profile.
Reproduce: `python3 scripts/bench/public/render_safety.py Examples/3md-in-3md.3md <out.md>`

What a human sees: the frontmatter degrades to a short block at the top,
each `@plane` directive line renders as a readable plain-text label, and
every body renders natively as markdown. Nothing is lost and nothing is
noise a reader cannot skim past.

## Rendered HTML (verbatim)

```html
<hr />
<h2>3md: 1.0
axis: section
title: 3md, explained in 3md</h2>
<p>This file is a 3md document that teaches 3md. Scrub the Z axis to read it in
order. The &quot;anatomy&quot; plane contains a fenced code block with a literal @plane
line inside it, which the parser treats as body text, not a new plane.</p>
<p>@plane z=0 label=&quot;what&quot;</p>
<h1>What is 3md</h1>
<p>Markdown with a Z axis. A document is ordinary Markdown sliced into planes
along one axis you name yourself: time, frame, layer, depth, space, anything.</p>
<p>@plane z=1 label=&quot;anatomy&quot;</p>
<h1>Anatomy</h1>
<p>A required frontmatter block declares the version (the magic marker) and the
axis. Each <code>@plane</code> directive starts a plane; the Markdown between directives is
that plane's body. Here is a whole 3md file shown inside a code block:</p>
<pre><code class="language-3md">---
3md: 1.0
axis: time
title: My Week
---
@plane z=0 label=&quot;Monday&quot;
# Monday
- [ ] Standup
</code></pre>
<p>The <code>@plane</code> line above sits inside a code fence, so this document still has
four planes, not five.</p>
<p>@plane z=2 label=&quot;axis&quot;</p>
<h1>The axis is yours</h1>
<p>The <code>axis:</code> value is free-form metadata. The same parser serves a planner
(time), an animation (frame), an annotated contract (layer), and a scene
(space). Tools decide how to lay the planes out.</p>
<p>@plane z=3 label=&quot;tooling&quot;</p>
<h1>Tooling</h1>
<p>Parse it in Swift (ThreeMD) or TypeScript (@corvidlabs/threemd), validate and
render it with the <code>threemd</code> CLI, and trust that both parsers agree, thanks to
the shared conformance suite.</p>
```
