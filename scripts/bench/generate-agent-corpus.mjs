#!/usr/bin/env node
// Public-evidence input agent-corpus-8000 (REQ-ThreeMD-048).
//
// Writes DIR/agent-corpus-8000.3md: a deterministic multi-plane document with
// 8,000 planes and well over 10,000 lines — the "index at 500 and 6,000"
// agent-access shape from hi/libraries.md LIBRARIES-10 — built with the ThreeMD
// TypeScript library and written by its legacy serializer. The output is checked
// against a pinned SHA-256 and size before anything is written, so the document
// never drifts. Content is derived from the plane index alone: no clock, no
// locale, no runtime randomness beyond the fixed seed.
//
// Run it under Node, the runtime the hash was recorded with.
//
// Usage: node scripts/bench/generate-agent-corpus.mjs --out DIR [--library PATH]
// Exit status: 0 when the file was written, 1 when the generated document
// differs from the pinned hash, 2 when the generator cannot run.

import { createHash } from "node:crypto";
import { mkdirSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const ROOT = fileURLToPath(new URL("../../", import.meta.url));
const EXPECTED = {
  file: "agent-corpus-8000.3md",
  bytes: 2_662_510,
  sha256: "039ee11e38688fc954abbfbf8c37dddb70d8889a19bd77734cd629ae4a58fda9",
};
const PLANE_COUNT = 8000;
const USAGE = "Usage: node scripts/bench/generate-agent-corpus.mjs --out DIR [--library PATH]\n";

function cannotRun(message) {
  console.error(`generate-agent-corpus.mjs: ${message}`);
  process.exit(2);
}

const options = { out: null, library: join(ROOT, "js/dist/index.js") };
{
  const args = process.argv.slice(2);
  for (let i = 0; i < args.length; i += 1) {
    if (args[i] === "--out") options.out = args[++i];
    else if (args[i] === "--library") options.library = args[++i];
    else cannotRun(`unknown argument ${args[i]}\n\n${USAGE}`);
  }
  if (!options.out) cannotRun(`--out is required\n\n${USAGE}`);
}

let library;
try {
  library = await import(pathToFileURL(resolve(options.library)).href);
} catch (error) {
  cannotRun(`cannot load ${options.library} (${error.message}). Build the library first: (cd js && bun run build).`);
}
const { parse, serialize } = library;

// MARK: - Deterministic content

const WORDS = ("record plane axis layer depth index slice entry note ledger token block cell node " +
  "stack queue glyph vector anchor signal packet frame shard tile grid vault cache stream " +
  "corvid raven harbor meadow summit ember cobalt quartz lantern willow orbit " +
  "café naïve résumé façade 日本語 東京 データ Ωmega αβγ ünïcödé").split(" ");

// A tiny deterministic mix so each plane's text differs without any state.
function mix(index, salt) {
  let h = (index * 0x9e3779b9 + salt * 0x85ebca6b) | 0;
  h = Math.imul(h ^ (h >>> 13), 0xc2b2ae35);
  return (h ^ (h >>> 16)) >>> 0;
}
const phrase = (index, salt, words) => {
  const parts = [];
  let state = mix(index, salt);
  for (let i = 0; i < words; i += 1) {
    state = mix(state, i + 1);
    parts.push(WORDS[state % WORDS.length]);
  }
  const text = parts.join(" ");
  return text.charAt(0).toUpperCase() + text.slice(1);
};

const planes = [];
for (let index = 0; index < PLANE_COUNT; index += 1) {
  const lines = [`# Record ${index}: ${phrase(index, 7, 3)}`];
  lines.push("");
  lines.push(phrase(index, 11, 12) + ".");
  lines.push("");
  lines.push(`- Index ${index} of ${PLANE_COUNT - 1}. Key \`${phrase(index, 13, 2).replace(/\s+/g, "-")}\` resolves record ${index}.`);
  lines.push(`- Cross-reference: see [[z=${mix(index, 17) % PLANE_COUNT}]] for the neighbouring ${phrase(index, 19, 2)}.`);
  const attributes = Object.create(null);
  attributes.schema = "agent-corpus/1";
  if (index % 4 === 0) attributes.kind = ["note", "scene", "step", "frame"][index % 4];
  planes.push({
    z: index,
    x: null,
    y: null,
    label: `Record ${index}: ${phrase(index, 23, 3)}`,
    attributes,
    body: lines.join("\n"),
  });
}

const document = {
  version: "1.1",
  axis: "record",
  title: "Agent corpus: 8,000 addressable records",
  metadata: {
    author: "public-evidence",
    generator: "bench/generate-agent-corpus.mjs",
    criterion: "LIBRARIES-10",
  },
  preamble: "A deterministic multi-plane document for measuring agent-scale 3md access: whole-document load and single-plane selection.",
  planes,
};

// MARK: - Check and write

const original = serialize(document);
const reparsed = parse(original);
if (reparsed.planes.length !== PLANE_COUNT) {
  console.error(`generate-agent-corpus.mjs: expected ${PLANE_COUNT} planes, got ${reparsed.planes.length}`);
  process.exit(1);
}
const bytes = new TextEncoder().encode(original);
const sha256 = createHash("sha256").update(bytes).digest("hex");
if (EXPECTED.sha256 === "PENDING") {
  console.error(`generate-agent-corpus.mjs: pins not recorded yet. The generated document is ${bytes.byteLength} B, ` +
    `SHA-256 ${sha256}. Embed these in EXPECTED, then re-run. Nothing was written.`);
  process.exit(1);
}
if (sha256 !== EXPECTED.sha256 || bytes.byteLength !== EXPECTED.bytes) {
  console.error(`generate-agent-corpus.mjs: the generated document differs from the pinned input: ${bytes.byteLength} B, ` +
    `SHA-256 ${sha256}; expected ${EXPECTED.bytes} B, SHA-256 ${EXPECTED.sha256}. Nothing was written.`);
  process.exit(1);
}
mkdirSync(options.out, { recursive: true });
const path = join(options.out, EXPECTED.file);
writeFileSync(path, bytes);
console.log(JSON.stringify({
  path, bytes: bytes.byteLength, lines: original.split("\n").length, planes: reparsed.planes.length, sha256,
}));
