# Differential Testing Suite

This directory contains the cross-language differential test suite for `starfuzz`.
It compiles the Gleam codebase to JavaScript and verifies its outputs directly against standard Python (`jellyfish`, `textdistance`) and Node (`natural`, `fast-levenshtein`) implementations.

---

## Folder Contents

* **[run.sh](file:///home/gnrfan/code/floss/gleam/starfuzz/extras/testing/differential/run.sh)**: An automated bash script that compiles the JS target, configures local dependencies, and runs the test suite.
* **[test_vectors.json](file:///home/gnrfan/code/floss/gleam/starfuzz/extras/testing/differential/test_vectors.json)**: The comparative test vector inputs. It includes complex edge cases such as long paragraphs (450+ characters), transposition chains, NFC vs NFD normalization forms, Zero-Width Joiner (ZWJ) emojis, and phonetic homophones.
* **[python_eval.py](file:///home/gnrfan/code/floss/gleam/starfuzz/extras/testing/differential/python_eval.py)**: Python evaluator script that imports standard libraries and outputs expected metric values into `python_results.json`.
* **[diff_test_runner.mjs](file:///home/gnrfan/code/floss/gleam/starfuzz/extras/testing/differential/diff_test_runner.mjs)**: The NodeJS ES-module runner that executes compiled Gleam JS functions and asserts equivalence against Python results.

---

## How to Run

Execute the automation runner from the repository root:

```bash
./extras/testing/differential/run.sh
```

### What the script does:
1. Compiles the Gleam code to JavaScript (`gleam build --target javascript`).
2. Creates an isolated local Python virtual environment at `venv/` (if missing) and installs `jellyfish` and `textdistance`.
3. Installs NodeJS dependencies (`natural`, `fast-levenshtein`) under `node_modules/` (if missing).
4. Runs the Python evaluator to dump expected outputs to `python_results.json` (git-ignored).
5. Runs the Node differential test runner to perform validation checks.

---

## Grapheme Correctness Discoveries

During implementation, we identified several edge cases demonstrating the architectural correctness of `starfuzz` relative to standard Python/Node packages:

### 1. Unicode Normalization Forms (NFC vs NFD)
Comparing `"café"` (NFC, 4 codepoints) vs `"café"` (NFD, 5 codepoints):
* **Standard Python `jellyfish`**: Hamming distance throws a length mismatch error because lengths differ on codepoints.
* **Gleam `starfuzz`**: Correctly normalizes both to exactly 4 graphemes, returning `Ok(1)` (1 substitution).
* **Standard Python `textdistance`**: Computes Optimal String Alignment (OSA) distance on codepoints, returning `2`. `starfuzz` computes on grapheme clusters, returning `1`.

### 2. Zero-Width Joiner (ZWJ) Emojis
Comparing `"👨‍👩‍👧‍👦"` (man ZWJ woman ZWJ girl ZWJ boy) vs `"👨‍👩‍👦"` (man ZWJ woman ZWJ boy):
* **Standard Python/Node**: Calculate metrics on raw codepoints/code units (e.g., length 11 vs 7 code units).
* **Gleam `starfuzz`**: Correctly treats each family emoji as exactly **1 grapheme cluster**.
