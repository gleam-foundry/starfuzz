//// A module providing distance calculation metrics.
//// Distance calculations compute the number of operational edits (lower values are closer)
//// required to transform one string into another.

import gleam/string
import gleam/list

/// Represents distance errors.
pub type HammingError {
  /// Returned when the two strings compared have different lengths (Hamming requires equal lengths).
  DifferentLengths
}

fn min3(x: Int, y: Int, z: Int) -> Int {
  let temp = case x < y {
    True -> x
    False -> y
  }
  case temp < z {
    True -> temp
    False -> z
  }
}

fn range(start: Int, end: Int) -> List(Int) {
  do_range(start, end, [])
}

fn do_range(start: Int, end: Int, acc: List(Int)) -> List(Int) {
  case start > end {
    True -> list.reverse(acc)
    False -> do_range(start + 1, end, [start, ..acc])
  }
}

/// Computes the Levenshtein distance between two strings (minimum insertion, deletion, or substitution edits).
///
/// Implemented using a tail-recursive row-state optimization requiring $O(m)$ auxiliary space.
pub fn levenshtein(a: String, b: String) -> Int {
  let a_chars = string.to_graphemes(a)
  let b_chars = string.to_graphemes(b)
  let b_len = list.length(b_chars)
  
  case list.length(a_chars) {
    0 -> b_len
    _ -> {
      case b_len {
        0 -> list.length(a_chars)
        _ -> {
          let initial_row = range(0, b_len)
          let #(_, final_row) = list.fold(a_chars, #(0, initial_row), fn(acc_state, a_char) {
            let #(i, prev_row) = acc_state
            let next_row = compute_next_row(prev_row, b_chars, a_char, i + 1, [i + 1])
            #(i + 1, next_row)
          })
          let assert Ok(last) = list.last(final_row)
          last
        }
      }
    }
  }
}

fn compute_next_row(
  old_row: List(Int),
  b_chars: List(String),
  a_char: String,
  curr_val: Int,
  acc: List(Int)
) -> List(Int) {
  case old_row, b_chars {
    [old_head, ..old_tail], [b_head, ..b_tail] -> {
      let assert Ok(old_next) = list.first(old_tail)
      let cost = case a_char == b_head {
        True -> 0
        False -> 1
      }
      let next_val = min3(curr_val + 1, old_next + 1, old_head + cost)
      compute_next_row(old_tail, b_tail, a_char, next_val, [next_val, ..acc])
    }
    _, _ -> {
      list.reverse(acc)
    }
  }
}

/// Computes the Optimal String Alignment (OSA / Restricted Damerau-Levenshtein) distance.
///
/// OSA computes insertions, deletions, substitutions, and adjacent transpositions,
/// but restricts transposition edits to prevent substrings from being edited twice.
///
/// Implemented using a tail-recursive double-row carrying optimization requiring $O(m)$ auxiliary space.
pub fn optimal_string_alignment(a: String, b: String) -> Int {
  let a_chars = string.to_graphemes(a)
  let b_chars = string.to_graphemes(b)
  let b_len = list.length(b_chars)
  
  case list.length(a_chars) {
    0 -> b_len
    _ -> {
      case b_len {
        0 -> list.length(a_chars)
        _ -> {
          let row_i_minus_2 = range(0, b_len)
          let row_i_minus_1 = range(0, b_len)
          
          let #(_, _, _, final_row) = list.fold(a_chars, #(0, "", row_i_minus_2, row_i_minus_1), fn(acc_state, a_char) {
            let #(i, prev_a_char, r2, r1) = acc_state
            let next_row = osa_step(
              r2,
              r1,
              b_chars,
              a_char,
              prev_a_char,
              "",
              i + 1,
              i,
              0,
              0,
              [i + 1]
            )
            #(i + 1, a_char, r1, next_row)
          })
          
          let assert Ok(last) = list.last(final_row)
          last
        }
      }
    }
  }
}

fn osa_step(
  row_i_minus_2: List(Int),
  row_i_minus_1: List(Int),
  b_chars: List(String),
  a_char: String,
  prev_a_char: String,
  prev_b_char: String,
  curr_val: Int,
  i: Int,
  j: Int,
  r2_prev: Int,
  acc: List(Int)
) -> List(Int) {
  case row_i_minus_2, row_i_minus_1, b_chars {
    [r2_head, ..r2_tail], [r1_head, ..r1_tail], [b_head, ..b_tail] -> {
      let assert Ok(r1_next) = list.first(r1_tail)
      let cost = case a_char == b_head {
        True -> 0
        False -> 1
      }
      let standard_val = min3(curr_val + 1, r1_next + 1, r1_head + cost)
      
      let next_val = case i > 0 && j > 0 && a_char != b_head && a_char == prev_b_char && b_head == prev_a_char {
        True -> {
          let trans_val = r2_prev + 1
          case trans_val < standard_val {
            True -> trans_val
            False -> standard_val
          }
        }
        False -> standard_val
      }
      
      osa_step(
        r2_tail,
        r1_tail,
        b_tail,
        a_char,
        prev_a_char,
        b_head,
        next_val,
        i,
        j + 1,
        r2_head,
        [next_val, ..acc]
      )
    }
    _, _, _ -> {
      list.reverse(acc)
    }
  }
}

/// Computes the Longest Common Subsequence length (LCS) between two strings.
///
/// Implemented using a tail-recursive row-state optimization requiring $O(m)$ auxiliary space.
pub fn longest_common_subsequence(a: String, b: String) -> Int {
  let a_chars = string.to_graphemes(a)
  let b_chars = string.to_graphemes(b)
  let b_len = list.length(b_chars)
  
  case list.length(a_chars) {
    0 -> 0
    _ -> {
      case b_len {
        0 -> 0
        _ -> {
          let initial_row = list.repeat(0, b_len + 1)
          let final_row = list.fold(a_chars, initial_row, fn(prev_row, a_char) {
            lcs_step(prev_row, b_chars, a_char, 0, [0])
          })
          let assert Ok(last) = list.last(final_row)
          last
        }
      }
    }
  }
}

fn lcs_step(
  old_row: List(Int),
  b_chars: List(String),
  a_char: String,
  curr_val: Int,
  acc: List(Int)
) -> List(Int) {
  case old_row, b_chars {
    [old_head, ..old_tail], [b_head, ..b_tail] -> {
      let assert Ok(old_next) = list.first(old_tail)
      let next_val = case a_char == b_head {
        True -> old_head + 1
        False -> {
          case old_next > curr_val {
            True -> old_next
            False -> curr_val
          }
        }
      }
      lcs_step(old_tail, b_tail, a_char, next_val, [next_val, ..acc])
    }
    _, _ -> {
      list.reverse(acc)
    }
  }
}

/// Computes the Hamming distance between two strings of equal length.
/// Returns an error if lengths differ.
pub fn hamming(a: String, b: String) -> Result(Int, HammingError) {
  let a_chars = string.to_graphemes(a)
  let b_chars = string.to_graphemes(b)
  case list.length(a_chars) == list.length(b_chars) {
    False -> Error(DifferentLengths)
    True -> {
      let diffs = list.zip(a_chars, b_chars)
        |> list.filter(fn(p) { p.0 != p.1 })
        |> list.length
      Ok(diffs)
    }
  }
}
