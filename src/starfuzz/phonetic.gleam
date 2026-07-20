//// A module providing phonetic matching capabilities.
//// Phonetic matching indexes words by how they sound (homophones),
//// allowing comparison regardless of spelling variations (e.g., "Robert" and "Rupert").

import gleam/string
import gleam/list

fn replacement(char: String) -> String {
  case char {
    "B" | "F" | "P" | "V" -> "1"
    "C" | "G" | "J" | "K" | "Q" | "S" | "X" | "Z" -> "2"
    "D" | "T" -> "3"
    "L" -> "4"
    "M" | "N" -> "5"
    "R" -> "6"
    _ -> "*"
  }
}

/// Encodes the input string into its Soundex representation (typically a letter followed by 3 numbers).
///
/// Under the Soundex rules:
/// - Letter casing is ignored.
/// - Adjacent duplicated sounds are collapsed.
/// - 'H' and 'W' act as silently omitted vowels unless they split different consonant sounds.
pub fn soundex(input: String) -> String {
  case string.is_empty(input) {
    True -> ""
    False -> {
      let upper = string.uppercase(input)
      let chars = string.to_graphemes(upper)
      
      let assert Ok(first) = list.first(chars)
      let assert Ok(tail) = list.rest(chars)
      
      let last_initial = replacement(first)
      
      let #(res_chars, _, _) = list.fold(tail, #([first], last_initial, 1), fn(state, char) {
        let #(acc, last, len) = state
        case len >= 4 {
          True -> state
          False -> {
            let sub = replacement(char)
            case sub != "*" {
              True -> {
                case sub != last {
                  True -> #([sub, ..acc], sub, len + 1)
                  False -> #(acc, sub, len)
                }
              }
              False -> {
                case char != "H" && char != "W" {
                  True -> #(acc, "*", len)
                  False -> #(acc, last, len)
                }
              }
            }
          }
        }
      })
      
      let result_string = string.join(list.reverse(res_chars), "")
      pad_zero(result_string)
    }
  }
}

fn pad_zero(s: String) -> String {
  case string.length(s) {
    len if len < 4 -> pad_zero(s <> "0")
    _ -> string.slice(s, 0, 4)
  }
}

/// Compares if two strings result in the exact same Soundex code.
pub fn same_soundex(a: String, b: String) -> Bool {
  soundex(a) == soundex(b)
}
