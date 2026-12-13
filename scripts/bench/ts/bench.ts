// Local performance harness for the TypeScript ThreeMD library, mirroring the
// operations and method of docs/design/threemd-2.1/perf-gate.md and the Rust
// and Swift harnesses. Runs the portable path only, per the perf gate: no
// node:zlib CRC and no host built-ins beyond the language runtime. Not published.
//
// Usage (from js/): bun run ../scripts/bench/ts/bench.ts --bench-dir ../bench --samples 7

import { parse, DocumentStorageCodec, DocumentStorageFormat, DocumentCompression } from "../../../js/src/index.ts";

interface Input {
  name: string;
  bytes: Uint8Array;
  text: string;
  document: ReturnType<typeof parse>;
  kind2: Uint8Array;
}

const args = process.argv.slice(2);
function arg(name: string, fallback: string): string {
  const index = args.indexOf(name);
  return index >= 0 && args[index + 1] ? args[index + 1] : fallback;
}
const samples = Number(arg("--samples", "7"));
const benchDir = arg("--bench-dir", "../../../bench");

const decoder = new TextDecoder();
const encoder = new TextEncoder();

async function loadInputs(): Promise<Input[]> {
  const inputs: Input[] = [];
  const glob = new Bun.Glob("*.3md");
  for (const name of ["synthetic-2000.3md", "sculpt-4096.3md"]) {
    const file = Bun.file(`${benchDir}/${name}`);
    const bytes = new Uint8Array(await file.arrayBuffer());
    const text = decoder.decode(bytes);
    const document = parse(text);
    const kind2 = DocumentStorageCodec.encode(document, DocumentStorageFormat.binary(DocumentCompression.None));
    inputs.push({ name, bytes, text, document, kind2 });
  }
  const exampleNames: string[] = [];
  for await (const path of glob.scan({ cwd: `${benchDir}/../Examples`, absolute: false })) {
    exampleNames.push(path);
  }
  exampleNames.sort();
  for (const name of exampleNames) {
    const file = Bun.file(`${benchDir}/../Examples/${name}`);
    const bytes = new Uint8Array(await file.arrayBuffer());
    const text = decoder.decode(bytes);
    const document = parse(text);
    const kind2 = DocumentStorageCodec.encode(document, DocumentStorageFormat.binary(DocumentCompression.None));
    inputs.push({ name: `examples/${name}`, bytes, text, document, kind2 });
  }
  return inputs;
}

function now(): number {
  return Number(process.hrtime.bigint()) / 1e9;
}

function median(values: number[]): number {
  const sorted = [...values].sort((a, b) => a - b);
  const mid = sorted.length >> 1;
  return sorted.length % 2 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2;
}

let sink = 0;

async function main(): Promise<void> {
  const inputs = await loadInputs();
  console.log(`ts-bench: ${inputs.length} inputs, ${samples} samples each`);

  const legacyTimes: number[] = [];
  const kind2DecodeTimes: number[] = [];
  const textEncodeTimes: number[] = [];
  const kind2EncodeTimes: number[] = [];
  let legacyBytes = 0;
  let kind2DecodeBytes = 0;
  let textEncodeBytes = 0;
  let kind2EncodeBytes = 0;

  for (const input of inputs) {
    const isCorpus = input.name.startsWith("examples/");

    // Warm-up passes.
    parse(input.text);
    DocumentStorageCodec.decode(input.kind2);
    DocumentStorageCodec.encode(input.document);
    DocumentStorageCodec.encode(input.document, DocumentStorageFormat.binary(DocumentCompression.None));

    const legacy: number[] = [];
    const kind2Decode: number[] = [];
    const textEncode: number[] = [];
    const kind2Encode: number[] = [];
    for (let i = 0; i < samples; i += 1) {
      let start = now();
      sink += parse(input.text).planes.length;
      legacy.push(now() - start);

      start = now();
      sink += DocumentStorageCodec.decode(input.kind2).planes.length;
      kind2Decode.push(now() - start);

      start = now();
      sink += DocumentStorageCodec.encode(input.document).length;
      textEncode.push(now() - start);

      start = now();
      sink += DocumentStorageCodec.encode(input.document, DocumentStorageFormat.binary(DocumentCompression.None)).length;
      kind2Encode.push(now() - start);
    }

    const legacyMedian = median(legacy);
    const kind2DecodeMedian = median(kind2Decode);
    const textEncodeMedian = median(textEncode);
    const kind2EncodeMedian = median(kind2Encode);

    if (!isCorpus) {
      const mib = input.text.length / (1024 * 1024);
      console.log(`  ${input.name}: legacy_parse ${(mib / legacyMedian).toFixed(2)} MiB/s`);
      console.log(`  kind2_decode ${(input.kind2.length / 1024 / 1024 / kind2DecodeMedian).toFixed(2)} MiB/s`);
      console.log(`  text_encode ${(mib / textEncodeMedian).toFixed(2)} MiB/s`);
      console.log(`  kind2_encode ${(input.kind2.length / 1024 / 1024 / kind2EncodeMedian).toFixed(2)} MiB/s`);
    }

    legacyTimes.push(legacyMedian);
    kind2DecodeTimes.push(kind2DecodeMedian);
    textEncodeTimes.push(textEncodeMedian);
    kind2EncodeTimes.push(kind2EncodeMedian);
    legacyBytes += encoder.encode(input.text).length;
    kind2DecodeBytes += input.kind2.length;
    textEncodeBytes += encoder.encode(input.text).length;
    kind2EncodeBytes += input.kind2.length;
  }

  const rate = (bytes: number, times: number[]): number =>
    bytes / 1024 / 1024 / times.reduce((a, b) => a + b, 0);

  console.log(`METRIC ts_legacy_parse_MiB_s=${rate(legacyBytes, legacyTimes).toFixed(3)}`);
  console.log(`METRIC ts_kind2_decode_MiB_s=${rate(kind2DecodeBytes, kind2DecodeTimes).toFixed(3)}`);
  console.log(`METRIC ts_text_encode_MiB_s=${rate(textEncodeBytes, textEncodeTimes).toFixed(3)}`);
  console.log(`METRIC ts_kind2_encode_MiB_s=${rate(kind2EncodeBytes, kind2EncodeTimes).toFixed(3)}`);
  console.log(`sink ${sink}`);
}

await main();
