// Local performance harness for the Rust `threemd` library.
//
// Measures the operations named in docs/design/threemd-2.1/perf-gate.md section 1:
//
//   legacy_parse   threemd::parse(text)
//   kind2_decode   storage::decode(encode(document, Binary(None), ..), ..)
//   text_encode    storage::encode(document, Text, ..)
//   kind2_encode   storage::encode(document, Binary(None), ..)
//
// Inputs (section 2): the pinned generator outputs synthetic-2000.3md and
// sculpt-4096.3md from bench/, plus every Examples/*.3md file as one aggregate
// sample. Throughput is MiB of source text per second; the primary metrics
// aggregate the two decode operations into parse_MiB_s and the two encode
// operations into encode_MiB_s (bytes of canonical text processed per second).
//
// Method (section 3, simplified for a local loop): probe once to choose
// repetitions so every operation-input pair runs at least ~25 ms per
// repetition, then take `--samples` samples (default 7). Per operation the
// median sample time is used. The harness prints `METRIC name=value` lines.
//
// This harness never mutates the library's behavior; it only times it.

use std::hint::black_box;
use std::time::{Duration, Instant};

use threemd::storage::{
    self, DocumentCompression, DocumentDecodeLimits, DocumentStorageFormat, OperationOptions,
};

const MIB: f64 = 1_048_576.0;
const PROBE_TARGET: Duration = Duration::from_millis(5);
const MIN_REPS: u32 = 1;
const MAX_REPS: u32 = 100;

struct Input {
    name: String,
    /// Canonical text bytes.
    text: Vec<u8>,
    /// Bounded decode of the text (the perf-gate `d`).
    document: threemd::Document,
    /// Payload kind 2 container of the document.
    kind2: Vec<u8>,
}

fn main() {
    let mut bench_dir = None;
    let mut samples = 7usize;
    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "--bench-dir" => bench_dir = args.next(),
            "--samples" => samples = args.next().and_then(|v| v.parse().ok()).unwrap_or(7),
            other => {
                eprintln!("rust-bench: unknown argument {other}");
                std::process::exit(2);
            }
        }
    }
    let bench_dir = bench_dir.unwrap_or_else(|| "../../bench".to_string());

    let mut inputs: Vec<Input> = Vec::new();
    for (name, path) in [
        ("synthetic-2000", format!("{bench_dir}/synthetic-2000.3md")),
        ("sculpt-4096", format!("{bench_dir}/sculpt-4096.3md")),
    ] {
        inputs.push(load_text(&path, &name));
    }
    // Examples corpus: every Examples/*.3md file, one aggregate sample.
    let mut examples: Vec<(String, Vec<u8>)> = Vec::new();
    let mut entries = std::fs::read_dir("Examples")
        .or_else(|_| std::fs::read_dir(format!("{bench_dir}/../Examples")))
        .unwrap_or_else(|error| {
            eprintln!("rust-bench: cannot read Examples: {error}");
            std::process::exit(2);
        });
    while let Some(entry) = entries.next().and_then(|r| r.ok()) {
        let path = entry.path();
        if path.extension().is_some_and(|e| e == "3md") {
            let name = path.file_name().unwrap().to_string_lossy().to_string();
            examples.push((name, std::fs::read(&path).unwrap()));
        }
    }
    examples.sort();
    let limits = DocumentDecodeLimits::default();
    let options = OperationOptions { cancellation: None };
    for (name, text) in &examples {
        let text = text.clone();
        let document = storage::decode(&text, &limits, &options)
            .unwrap_or_else(|e| fail(&format!("Examples/{name}: {e}")));
        let kind2 = storage::encode(&document, DocumentStorageFormat::Binary(DocumentCompression::None), &limits, &options)
            .unwrap_or_else(|e| fail(&format!("Examples/{name}: {e}")));
        inputs.push(Input { name: format!("examples/{name}"), text, document, kind2 });
    }

    // Probe: pick repetitions per (operation, input) so each run lasts >= PROBE_TARGET.
    let operations = ["legacy_parse", "kind2_decode", "text_encode", "kind2_encode"];
    let mut reps: Vec<Vec<u32>> = Vec::new();
    for op in 0..operations.len() {
        let mut row = Vec::new();
        for input in &inputs {
            let started = Instant::now();
            run_once(op, input, &limits, &options);
            let elapsed = started.elapsed().as_secs_f64().max(1e-9);
            let mut repeats = ((PROBE_TARGET.as_secs_f64() / elapsed).ceil() as u32).max(MIN_REPS);
            repeats = repeats.clamp(MIN_REPS, MAX_REPS);
            row.push(repeats);
        }
        reps.push(row);
    }

    // Warm-up: one full pass over everything.
    for op in 0..operations.len() {
        for (index, input) in inputs.iter().enumerate() {
            for _ in 0..reps[op][index] {
                run_once(op, input, &limits, &options);
            }
        }
    }

    // Samples: each sample times every operation over every input once.
    let mut sample_times = vec![Vec::with_capacity(samples); operations.len()];
    for _ in 0..samples {
        for op in 0..operations.len() {
            let started = Instant::now();
            for (index, input) in inputs.iter().enumerate() {
                for _ in 0..reps[op][index] {
                    run_once(op, input, &limits, &options);
                }
            }
            sample_times[op].push(started.elapsed().as_secs_f64());
        }
    }

    // Median sample time per operation; throughput = total bytes / median seconds.
    let mut medians = Vec::new();
    for times in &sample_times {
        let mut sorted = times.clone();
        sorted.sort_by(|a, b| a.total_cmp(b));
        medians.push(sorted[sorted.len() / 2]);
    }

    let input_bytes: f64 = inputs.iter().map(|i| i.text.len() as f64).sum();
    let op_metrics = |op: usize| {
        let bytes: f64 = inputs
            .iter()
            .enumerate()
            .map(|(index, input)| input.text.len() as f64 * reps[op][index] as f64)
            .sum();
        bytes / MIB / medians[op]
    };
    let legacy = op_metrics(0);
    let kind2_decode = op_metrics(1);
    let text_encode = op_metrics(2);
    let kind2_encode = op_metrics(3);

    let parse_bytes = input_bytes * 2.0;
    let parse_seconds = medians[0] + medians[1];
    let encode_bytes = input_bytes * 2.0;
    let encode_seconds = medians[2] + medians[3];

    println!(
        "inputs: synthetic-2000, sculpt-4096, {} Examples files ({} MiB canonical text)",
        examples.len(),
        input_bytes / MIB
    );
    println!("samples: {samples}, median sample times: legacy_parse {:.4}s kind2_decode {:.4}s text_encode {:.4}s kind2_encode {:.4}s",
        medians[0], medians[1], medians[2], medians[3]);
    println!("METRIC parse_MiB_s={:.3}", parse_bytes / MIB / parse_seconds);
    println!("METRIC encode_MiB_s={:.3}", encode_bytes / MIB / encode_seconds);
    println!("METRIC legacy_parse_MiB_s={legacy:.3}");
    println!("METRIC kind2_decode_MiB_s={kind2_decode:.3}");
    println!("METRIC text_encode_MiB_s={text_encode:.3}");
    println!("METRIC kind2_encode_MiB_s={kind2_encode:.3}");
}

fn run_once(op: usize, input: &Input, limits: &DocumentDecodeLimits, options: &OperationOptions) {
    match op {
        0 => {
            let text = std::str::from_utf8(black_box(&input.text)).unwrap();
            let document = threemd::parse(black_box(text)).expect("legacy parse");
            black_box(document.planes.len());
        }
        1 => {
            let document = storage::decode(black_box(&input.kind2), limits, options).expect("kind2 decode");
            black_box(document.planes.len());
        }
        2 => {
            let encoded = storage::encode(
                black_box(&input.document),
                DocumentStorageFormat::Text,
                limits,
                options,
            )
            .expect("text encode");
            black_box(encoded.len());
        }
        _ => {
            let encoded = storage::encode(
                black_box(&input.document),
                DocumentStorageFormat::Binary(DocumentCompression::None),
                limits,
                options,
            )
            .expect("kind2 encode");
            black_box(encoded.len());
        }
    }
}

fn load_text(path: &str, name: &str) -> Input {
    let text = std::fs::read(path).unwrap_or_else(|e| fail(&format!("{path}: {e}")));
    let limits = DocumentDecodeLimits::default();
    let options = OperationOptions { cancellation: None };
    let document = storage::decode(&text, &limits, &options)
        .unwrap_or_else(|e| fail(&format!("{name}: {e}")));
    let kind2 = storage::encode(&document, DocumentStorageFormat::Binary(DocumentCompression::None), &limits, &options)
        .unwrap_or_else(|e| fail(&format!("{name}: {e}")));
    Input { name: name.to_string(), text, document, kind2 }
}

fn fail(message: &str) -> ! {
    eprintln!("rust-bench: {message}");
    std::process::exit(2);
}
