//// A module providing similarity scoring algorithms.
//// Similarity scores are normalized between `0.0` (completely different) and `1.0` (identical).

import gleam/string
import gleam/list
import gleam/dict
import gleam/int
import gleam/float
import gleam/set
import starfuzz/distance

/// Computes normalized Levenshtein similarity.
/// Returns a value between `0.0` and `1.0`.
pub fn levenshtein(a: String, b: String) -> Float {
  let a_chars = string.to_graphemes(a)
  let b_chars = string.to_graphemes(b)
  let len_a = list.length(a_chars)
  let len_b = list.length(b_chars)
  
  case len_a == 0 && len_b == 0 {
    True -> 1.0
    False -> {
      let max_len = case len_a > len_b {
        True -> len_a
        False -> len_b
      }
      let dist = distance.levenshtein(a, b)
      1.0 -. int.to_float(dist) /. int.to_float(max_len)
    }
  }
}

/// Computes the Jaro similarity score between two strings.
/// Returns a value between `0.0` and `1.0`.
pub fn jaro(a: String, b: String) -> Float {
  let a_chars = string.to_graphemes(a)
  let b_chars = string.to_graphemes(b)
  let len_a = list.length(a_chars)
  let len_b = list.length(b_chars)
  
  case len_a == 0 && len_b == 0 {
    True -> 1.0
    False -> {
      case len_a == 0 || len_b == 0 {
        True -> 0.0
        False -> {
          let max_len = case len_a > len_b {
            True -> len_a
            False -> len_b
          }
          let search_range = case max_len / 2 - 1 {
            r if r < 0 -> 0
            r -> r
          }
          
          let a_indexed = list.index_map(a_chars, fn(c, i) { #(c, i) })
          let b_indexed = list.index_map(b_chars, fn(c, i) { #(c, i) })
          
          let #(matched_a, matched_b_indices) = list.fold(
            a_indexed,
            #([], set.new()),
            fn(state, item) {
              let #(acc, matched_b) = state
              let #(a_char, i) = item
              
              let match_b = list.find(b_indexed, fn(b_item) {
                let #(b_char, j) = b_item
                b_char == a_char
                && j >= i - search_range
                && j <= i + search_range
                && !set.contains(matched_b, j)
              })
              
              case match_b {
                Ok(#(_, j)) -> {
                  #([item, ..acc], set.insert(matched_b, j))
                }
                Error(Nil) -> {
                  #(acc, matched_b)
                }
              }
            }
          )
          
          let matches_count = list.length(matched_a)
          case matches_count {
            0 -> 0.0
            _ -> {
              let matched_a_ordered = list.reverse(matched_a)
              let matched_b_ordered = list.filter(b_indexed, fn(item) {
                set.contains(matched_b_indices, item.1)
              })
              
              let mismatches = list.zip(matched_a_ordered, matched_b_ordered)
                |> list.filter(fn(p) {
                  let #(#(char_a, _), #(char_b, _)) = p
                  char_a != char_b
                })
                |> list.length
              
              let transpositions = mismatches / 2
              
              let m = int.to_float(matches_count)
              let la = int.to_float(len_a)
              let lb = int.to_float(len_b)
              let t = int.to_float(transpositions)
              
              {{m /. la} +. {m /. lb} +. {{m -. t} /. m}} /. 3.0
            }
          }
        }
      }
    }
  }
}

/// Computes the Jaro-Winkler similarity score between two strings.
///
/// Winkler's optimization adds a prefix boost (up to 4 characters) to Jaro's score
/// if the strings start with the exact same prefix.
pub fn jaro_winkler(a: String, b: String) -> Float {
  let jaro_score = jaro(a, b)
  case jaro_score >. 0.7 {
    False -> jaro_score
    True -> {
      let a_chars = string.to_graphemes(a)
      let b_chars = string.to_graphemes(b)
      let prefix_len = common_prefix_len(a_chars, b_chars, 0)
      
      jaro_score +. 0.1 *. int.to_float(prefix_len) *. {1.0 -. jaro_score}
    }
  }
}

fn common_prefix_len(a: List(String), b: List(String), count: Int) -> Int {
  case count < 4, a, b {
    True, [ha, ..ta], [hb, ..tb] if ha == hb -> {
      common_prefix_len(ta, tb, count + 1)
    }
    _, _, _ -> count
  }
}

fn list_frequencies(items: List(a)) -> dict.Dict(a, Int) {
  list.fold(items, dict.new(), fn(acc, item) {
    case dict.get(acc, item) {
      Ok(count) -> dict.insert(acc, item, count + 1)
      Error(Nil) -> dict.insert(acc, item, 1)
    }
  })
}

fn intersection_size(a: List(a), b: List(a)) -> Int {
  let a_freqs = list_frequencies(a)
  let #(size, _) = list.fold(b, #(0, a_freqs), fn(state, item) {
    let #(count, freqs) = state
    case dict.get(freqs, item) {
      Ok(freq) if freq > 0 -> {
        #(count + 1, dict.insert(freqs, item, freq - 1))
      }
      _ -> #(count, freqs)
    }
  })
  size
}

/// Computes Sørensen-Dice similarity over token multisets.
/// Returns a value between `0.0` and `1.0`.
pub fn dice(a: List(a), b: List(a)) -> Float {
  let len_a = list.length(a)
  let len_b = list.length(b)
  case len_a == 0 && len_b == 0 {
    True -> 1.0
    False -> {
      let isect = intersection_size(a, b)
      2.0 *. int.to_float(isect) /. int.to_float(len_a + len_b)
    }
  }
}

/// Computes Jaccard similarity index over token multisets.
/// Returns a value between `0.0` and `1.0`.
pub fn jaccard(a: List(a), b: List(a)) -> Float {
  let len_a = list.length(a)
  let len_b = list.length(b)
  case len_a == 0 && len_b == 0 {
    True -> 1.0
    False -> {
      let isect = intersection_size(a, b)
      int.to_float(isect) /. int.to_float(len_a + len_b - isect)
    }
  }
}

/// Computes Cosine similarity of token frequency vectors (bag-of-words model).
/// Returns a value between `0.0` and `1.0`.
pub fn cosine(a: List(a), b: List(a)) -> Float {
  let len_a = list.length(a)
  let len_b = list.length(b)
  case len_a == 0 && len_b == 0 {
    True -> 1.0
    False -> {
      case len_a == 0 || len_b == 0 {
        True -> 0.0
        False -> {
          let a_freqs = list_frequencies(a)
          let b_freqs = list_frequencies(b)
          
          let dot = dict.fold(a_freqs, 0.0, fn(acc, item, count_a) {
            case dict.get(b_freqs, item) {
              Ok(count_b) -> acc +. int.to_float(count_a) *. int.to_float(count_b)
              Error(Nil) -> acc
            }
          })
          
          let norm_a = float.square_root(
            dict.fold(a_freqs, 0.0, fn(acc, _, count) {
              let f = int.to_float(count)
              acc +. f *. f
            })
          )
          
          let norm_b = float.square_root(
            dict.fold(b_freqs, 0.0, fn(acc, _, count) {
              let f = int.to_float(count)
              acc +. f *. f
            })
          )
          
          case norm_a, norm_b {
            Ok(na), Ok(nb) if na >. 0.0 && nb >. 0.0 -> {
              dot /. {na *. nb}
            }
            _, _ -> 0.0
          }
        }
      }
    }
  }
}
