#!/usr/bin/env bash
# Public-evidence measurement for REQ-ThreeMD-048: one command, all languages.
#
# Regenerates the pinned agent corpus when missing, then runs the Rust,
# TypeScript, and Swift measurement programs and prints their METRIC lines.
# Reports honest per-language numbers; no normalization.
#
# Usage: scripts/bench/public/run-all.sh [--samples N]
# Env:   AGENT_BENCH_DIR (default: <repo>/bench) where the corpus lives.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
SAMPLES=5
if [[ "${1:-}" == "--samples" ]]; then
  SAMPLES="${2:?--samples needs a number}"
fi
BENCH_DIR="${AGENT_BENCH_DIR:-$ROOT/bench}"
CORPUS="$BENCH_DIR/agent-corpus-8000.3md"

if [[ ! -f "$CORPUS" ]]; then
  echo "regenerating pinned corpus into $BENCH_DIR" >&2
  node "$ROOT/scripts/bench/generate-agent-corpus.mjs" --out "$BENCH_DIR" >&2
fi

echo "== TypeScript (node $(node --version)) =="
node "$ROOT/scripts/bench/public/agent-bench-ts.mjs" --corpus "$CORPUS" --samples "$SAMPLES"

echo "== Rust (cargo, stock release profile) =="
RUST_BIN=/tmp/agent-bench-rust-target/release/agent-bench-rust
CARGO_TARGET_DIR=/tmp/agent-bench-rust-target cargo build --release --quiet --manifest-path "$ROOT/scripts/bench/public/agent-bench-rust/Cargo.toml"
"$RUST_BIN" --corpus "$CORPUS" --samples "$SAMPLES"

echo "== Swift ($(swift --version 2>/dev/null | head -1)) =="
SWIFT_DIR="$ROOT/scripts/bench/public/agent-bench-swift"
( cd "$SWIFT_DIR" && swift build -c release --quiet )
"$SWIFT_DIR/.build/release/agent-bench-swift" --corpus "$CORPUS" --samples "$SAMPLES"
