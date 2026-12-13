use std::hint::black_box;

fn main() {
    let root = std::path::Path::new("../");
    use threemd::storage::{self, DocumentStorageFormat};
    use threemd::{DocumentDecodeLimits, OperationOptions};
    let limits = DocumentDecodeLimits::default();
    let options = OperationOptions { cancellation: None };
    let mut docs = Vec::new();
    for name in ["bench/synthetic-2000.3md", "bench/sculpt-4096.3md"] {
        let text = std::fs::read_to_string(root.join(name)).unwrap();
        docs.push(threemd::parse(&text).unwrap());
    }
    let dir = root.join("Examples");
    let mut files: Vec<_> = std::fs::read_dir(dir).unwrap()
        .filter_map(|e| e.ok()).map(|e| e.path())
        .filter(|p| p.extension().map_or(false, |x| x == "3md"))
        .collect();
    files.sort();
    for p in files {
        let text = std::fs::read_to_string(p).unwrap();
        docs.push(threemd::parse(&text).unwrap());
    }
    let mut acc = 0usize;
    for _ in 0..3 { for d in &docs { let e = storage::encode(black_box(d), DocumentStorageFormat::Text, &limits, &options).unwrap(); acc += e.len(); } }
    for _ in 0..6000 { for d in &docs { let e = storage::encode(black_box(d), DocumentStorageFormat::Text, &limits, &options).unwrap(); acc += e.len(); } }
    eprintln!("acc={acc}");
}
