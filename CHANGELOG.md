# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.1.0] - 2026-07-19

Initial release of the `starfuzz` fuzzy matching toolkit for Gleam.

### Added
- **starfuzz/normalize**: Reusable normalizer builder supporting case-folding, trimming, collapsing whitespace, and custom punctuation removal/replacement.
- **starfuzz/tokenize**: Grapheme character tokenization, whitespace word tokenization, and arbitrary character/word n-gram generation.
- **starfuzz/phonetic**: Soundex phonetic encoder and comparison helper.
- **starfuzz/distance**: Pure functional, tail-recursive, row-based $O(m)$ space distance metrics for Levenshtein, Optimal String Alignment (OSA), Longest Common Subsequence length (LCS), and Hamming distance.
- **starfuzz/similarity**: Similarity scores normalized between 0.0 and 1.0, including normalized Levenshtein, Jaro, Jaro-Winkler, multiset Sørensen-Dice, multiset Jaccard, and Cosine similarity.
- **starfuzz/search**: In-memory candidate search with SearchBuilder, selector functions, score thresholds, limits, and deterministic ordering.
- **starfuzz/rank**: Rank signal aggregation and score composition builder with auto-normalized weights.
- **starfuzz/resolver**: Structured entity resolution comparing record fields with weights, thresholds, and confidence level mapping (High, Medium, Low).
- **starfuzz/benchmark**: Suite runner comparing execution speeds of algorithms with portable millisecond FFI timing across Erlang and JavaScript targets.
