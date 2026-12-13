#!/usr/bin/env node
// Public-evidence measurement for REQ-ThreeMD-048 (TypeScript, run under Node).
//
// Same five measurements as agent-bench-rust over the pinned agent corpus:
// text parse, text encode, kind-2 decode, kind-2 encode, and single-plane
// selection (z=500) through the existing public API. Prints METRIC lines.
// Method: one warm-up, probe-chosen repetitions (>= 20 ms per timed pass),
// median of N samples (default 5). No JIT-priming beyond the warm-up.
//
// Usage: node scripts/bench/public/agent-bench-ts.mjs --corpus FILE [--samples N] [--library PATH]

import { readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { performance } from "node:perf_hooks";

const ROOT = fileURLToPath(new URL("../../../", import.meta.url));
const MIB = 1_048_576;
const PROBE_TARGET_MS = 20;
const SELECT_Z = 500;

function fail(message) {
  console.error(`agent-bench-ts.mjs: ${message}`);
  process.exit(1);
}

const options = { corpus: null, samples: 5, library: join(ROOT, "js/dist/index.js") };
{
  const args = process.argv.slice(2);
  for (let i = 0; i < args.length; i += 1) {
    if (args[i] === "--corpus") options.corpus = args[++i];
    else if (args[i] === "--samples") options.samples = Number(args[++i]);
    else if (args[i] === "--library") options.library = args[++i];
    else fail(`unknown argument ${args[i]}`);
  }
  if (!options.corpus) fail("--corpus is required");
}

let library;
try {
  library = await import(pathToFileURL(resolve(options.library)).href);
} catch (error) {
  fail(`cannot load ${options.library} (${error.message}). Build first: (cd js && bun run build).`);
}
const { DocumentStorageCodec, DocumentStorageFormat, parse } = library;

const textBytes = readFileSync(options.corpus);
const text = new TextDecoder().decode(textBytes);
const bytes = textBytes.byteLength;

const document = parse(text);
if (document.planes.length === 0 || !document.planes.some((p) => p.z === SELECT_Z)) {
  fail(`corpus has no plane with z=${SELECT_Z}`);
}
const kind2 = DocumentStorageCodec.encode(document, DocumentStorageFormat.binary());

const median = (values) => {
  const sorted = [...values].sort((a, b) => a - b);
  const n = sorted.length;
  return n % 2 ? sorted[(n - 1) / 2] : (sorted[n / 2 - 1] + sorted[n / 2]) / 2;
};

const operations = [
  () => parse(text),
  () => DocumentStorageCodec.decode(kind2),
  () => DocumentStorageCodec.encode(document, DocumentStorageFormat.text),
  () => DocumentStorageCodec.encode(document, DocumentStorageFormat.binary()),
];
const names = ["text_parse", "kind2_decode", "text_encode", "kind2_encode"];

// Warm-up.
for (const run of operations) run();

const medians = [];
for (const run of operations) {
  const one = performance.now();
  run();
  const oneMs = Math.max(performance.now() - one, 0.001);
  const reps = Math.max(Math.ceil(PROBE_TARGET_MS / oneMs), 1);
  const times = [];
  for (let sample = 0; sample < options.samples; sample += 1) {
    const started = performance.now();
    for (let rep = 0; rep < reps; rep += 1) run();
    times.push((performance.now() - started) / reps);
  }
  medians.push(median(times));
}

const selectOnce = (withParse) => {
  const started = performance.now();
  const doc = withParse ? parse(text) : document;
  const found = doc.planes.some((plane) => plane.z === SELECT_Z);
  const elapsed = performance.now() - started;
  if (!found) fail("selection lost the plane");
  return elapsed;
};
const selectTimes = [];
const totalTimes = [];
for (let sample = 0; sample < options.samples; sample += 1) {
  selectTimes.push(selectOnce(false));
  totalTimes.push(selectOnce(true));
}

console.log(`corpus: ${options.corpus} (${bytes} bytes, ${document.planes.length} planes)`);
names.forEach((name, index) => {
  console.log(`METRIC ts_${name}_MiB_s=${(bytes / MIB / (medians[index] / 1000)).toFixed(3)}`);
});
console.log(`METRIC ts_plane_select_ms=${median(selectTimes).toFixed(4)}`);
console.log(`METRIC ts_plane_select_total_ms=${median(totalTimes).toFixed(4)}`);
