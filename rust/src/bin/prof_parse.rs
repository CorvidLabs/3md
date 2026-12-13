use std::hint::black_box;

fn main() {
    let root = std::path::Path::new("../");
    let mut texts: Vec<String> = Vec::new();
    for name in ["bench/synthetic-2000.3md", "bench/sculpt-4096.3md"] {
        texts.push(std::fs::read_to_string(root.join(name)).unwrap());
    }
    let dir = root.join("Examples");
    let mut files: Vec<_> = std::fs::read_dir(dir).unwrap()
        .filter_map(|e| e.ok()).map(|e| e.path())
        .filter(|p| p.extension().map_or(false, |x| x == "3md"))
        .collect();
    files.sort();
    for p in files { texts.push(std::fs::read_to_string(p).unwrap()); }
    let mut acc = 0usize;
    for _ in 0..3 { for t in &texts { if let Ok(d) = threemd::parse(black_box(t)) { acc += d.planes.len(); } } }
    for _ in 0..3000 { for t in &texts { if let Ok(d) = threemd::parse(black_box(t)) { acc += d.planes.len(); } } }
    eprintln!("acc={acc}");
}
