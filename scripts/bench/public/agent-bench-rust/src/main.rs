// Public-evidence measurement for REQ-ThreeMD-048 (Rust).
//
// Measures, over the pinned agent corpus: text parse, text encode, kind-2
// decode, kind-2 encode, and single-plane selection ("index 500") through the
// existing public API — decode the document, then scan its planes for z=500.
// Prints METRIC lines. Method: one warm-up, probe-chosen repetitions so each
// timed pass lasts >= 20 ms, median of N samples (default 5).
//
// Usage: agent-bench-rust --corpus FILE [--samples N]

use std::hint::black_box;
use std::time::{Duration, Instant};

use threemd::storage::{
    self, DocumentCompression, DocumentDecodeLimits, DocumentStorageFormat, OperationOptions,
};

const MIB: f64 = 1_048_576.0;
const PROBE_TARGET: Duration = Duration::from_millis(20);
const SELECT_Z: f64 = 500.0;

fn fail(message: String) -> ! {
    eprintln!("agent-bench-rust: {message}");
    std::process::exit(1);
}

fn median(mut values: Vec<f64>) -> f64 {
    values.sort_by(|a, b| a.partial_cmp(b).unwrap());
    let n = values.len();
    if n % 2 == 1 {
        values[n / 2]
    } else {
        (values[n / 2 - 1] + values[n / 2]) / 2.0
    }
}

fn main() {
    let mut corpus = None;
    let mut samples = 5usize;
    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "--corpus" => corpus = args.next(),
            "--samples" => samples = args.next().and_then(|v| v.parse().ok()).unwrap_or(5),
            other => fail(format!("unknown argument {other}")),
        }
    }
    let corpus = corpus.unwrap_or_else(|| fail("missing --corpus FILE".into()));
    let text = std::fs::read(&corpus).unwrap_or_else(|e| fail(format!("cannot read {corpus}: {e}")));
    let limits = DocumentDecodeLimits::default();
    let options = OperationOptions { cancellation: None };

    // Build the derived inputs once, exactly as the perf-gate harness does.
    let document = storage::decode(&text, &limits, &options).unwrap_or_else(|e| fail(format!("decode: {e}")));
    let plane_count = document.planes.len();
    let selected = document.planes.iter().find(|plane| plane.z == SELECT_Z);
    if selected.is_none() {
        fail(format!("corpus has no plane with z={SELECT_Z}"));
    }
    let kind2 = storage::encode(
        &document,
        DocumentStorageFormat::Binary(DocumentCompression::None),
        &limits,
        &options,
    )
    .unwrap_or_else(|e| fail(format!("kind2 encode: {e}")));
    let bytes = text.len() as f64;

    // One untimed warm-up pass through every operation.
    let _ = storage::decode(black_box(&text), &limits, &options).unwrap();
    let _ = storage::decode(black_box(&kind2), &limits, &options).unwrap();

    // Probe once per operation to choose repetitions.
    let time_once = |op: usize| -> f64 {
        let started = Instant::now();
        match op {
            0 => {
                let value = storage::decode(black_box(&text), &limits, &options).unwrap();
                black_box(value);
            }
            1 => {
                let value = storage::decode(black_box(&kind2), &limits, &options).unwrap();
                black_box(value);
            }
            2 => {
                let value =
                    storage::encode(black_box(&document), DocumentStorageFormat::Text, &limits, &options).unwrap();
                black_box(value);
            }
            _ => {
                let value = storage::encode(
                    black_box(&document),
                    DocumentStorageFormat::Binary(DocumentCompression::None),
                    &limits,
                    &options,
                )
                .unwrap();
                black_box(value);
            }
        }
        started.elapsed().as_secs_f64()
    };
    let mut reps = Vec::new();
    for op in 0..4 {
        let one = time_once(op);
        reps.push(((PROBE_TARGET.as_secs_f64() / one).ceil() as u32).max(1));
    }

    let mut medians = Vec::new();
    for op in 0..4 {
        let mut times = Vec::new();
        for _ in 0..samples {
            let started = Instant::now();
            for _ in 0..reps[op] {
                time_once(op);
            }
            times.push(started.elapsed().as_secs_f64() / reps[op] as f64);
        }
        medians.push(median(times));
    }

    // Plane selection: decode then scan for z=500, timed as selection-only and
    // as parse-plus-selection.
    let select_with_parse = || -> f64 {
        let started = Instant::now();
        let decoded = storage::decode(black_box(&text), &limits, &options).unwrap();
        let found = decoded.planes.iter().find(|plane| plane.z == SELECT_Z).is_some();
        let elapsed = started.elapsed().as_secs_f64();
        black_box(found);
        elapsed
    };
    let select_only = || -> f64 {
        let started = Instant::now();
        let found = black_box(&document).planes.iter().find(|plane| plane.z == SELECT_Z).is_some();
        let elapsed = started.elapsed().as_secs_f64();
        black_box(found);
        elapsed
    };
    let mut select_times = Vec::new();
    let mut total_times = Vec::new();
    for _ in 0..samples {
        select_times.push(select_only() * 1000.0);
        total_times.push(select_with_parse() * 1000.0);
    }

    println!("corpus: {corpus} ({} bytes, {plane_count} planes)", text.len());
    println!("METRIC rust_text_parse_MiB_s={:.3}", bytes / MIB / medians[0]);
    println!("METRIC rust_kind2_decode_MiB_s={:.3}", bytes / MIB / medians[1]);
    println!("METRIC rust_text_encode_MiB_s={:.3}", bytes / MIB / medians[2]);
    println!("METRIC rust_kind2_encode_MiB_s={:.3}", bytes / MIB / medians[3]);
    println!("METRIC rust_plane_select_ms={:.4}", median(select_times));
    println!("METRIC rust_plane_select_total_ms={:.4}", median(total_times));
}
