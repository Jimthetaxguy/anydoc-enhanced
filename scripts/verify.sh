#!/usr/bin/env bash
# Local merge gate. Runs the "Verify" commands from AGENTS.md, which match
# .github/workflows/ci.yml. Hosted CI stays on for this public repo; this runs
# in addition to it.
#   public hygiene, cargo fmt, clippy -D warnings, tests, release build
#   Python skill tests against the release binary
#   cargo deny (only when cargo-deny is installed)
# Not run here: the MSRV (Rust 1.88) job, the macOS matrix, and the wheel build.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> public hygiene"
bash scripts/check-public-hygiene.sh
echo "==> cargo fmt --all -- --check"
cargo fmt --all -- --check
echo "==> cargo clippy --workspace --all-targets --locked -- -D warnings"
cargo clippy --workspace --all-targets --locked -- -D warnings
echo "==> cargo test --workspace --locked"
cargo test --workspace --locked
echo "==> cargo build --workspace --release --locked"
cargo build --workspace --release --locked

echo "==> skill tests"
target_dir="${CARGO_TARGET_DIR:-target}"
PDF_INSPECTOR_MCP_BIN="$target_dir/release/pdf-inspector-mcp" python3 skills/anydoc-enhanced/tests/test_scripts.py

if command -v cargo-deny >/dev/null; then
  echo "==> cargo deny"
  cargo deny --all-features --locked check advisories licenses bans sources
else
  echo "skipped: cargo-deny not installed"
fi
echo "verify: OK"
