#!/usr/bin/env bash
set -e

# Resolve directories
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"

echo "=== 1. Building Gleam JS Target ==="
cd "$ROOT_DIR"
gleam build --target javascript

echo "=== 2. Setting up Python Virtual Environment ==="
if [ ! -d "$SCRIPT_DIR/venv" ]; then
  python3 -m venv "$SCRIPT_DIR/venv"
  "$SCRIPT_DIR/venv/bin/pip" install --upgrade pip
  "$SCRIPT_DIR/venv/bin/pip" install jellyfish textdistance
else
  echo "Python venv already exists."
fi

echo "=== 3. Setting up Node Dependencies ==="
cd "$SCRIPT_DIR"
if [ ! -d "node_modules" ]; then
  npm install
else
  echo "Node modules already exist."
fi

echo "=== 4. Running Python Evaluator ==="
"$SCRIPT_DIR/venv/bin/python3" "$SCRIPT_DIR/python_eval.py"

echo "=== 5. Running Node Differential Runner ==="
node "$SCRIPT_DIR/diff_test_runner.mjs"

echo "=== SUCCESS ==="
