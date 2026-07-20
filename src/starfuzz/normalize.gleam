//// A module providing text normalization capabilities.
//// Normalization is typically the first step before calculating text similarities,
//// ensuring formatting differences (casing, spaces, punctuation) do not distort scores.

import gleam/string
import gleam/list

/// An immutable normalizer configuration.
pub type Normalizer {
  Normalizer(
    lowercase: Bool,
    trim: Bool,
    collapse_whitespace: Bool,
    remove_punctuation: Bool,
    replace_punctuation_with_space: Bool,
  )
}

/// Creates a new default normalizer with all options disabled.
pub fn new() -> Normalizer {
  Normalizer(
    lowercase: False,
    trim: False,
    collapse_whitespace: False,
    remove_punctuation: False,
    replace_punctuation_with_space: False,
  )
}

/// Configures the normalizer to convert all text to lowercase.
pub fn with_lowercase(normalizer: Normalizer) -> Normalizer {
  Normalizer(..normalizer, lowercase: True)
}

/// Configures the normalizer to trim leading and trailing whitespaces.
pub fn with_trim(normalizer: Normalizer) -> Normalizer {
  Normalizer(..normalizer, trim: True)
}

/// Configures the normalizer to collapse multiple consecutive whitespaces into a single space.
pub fn with_collapsed_whitespace(normalizer: Normalizer) -> Normalizer {
  Normalizer(..normalizer, collapse_whitespace: True)
}

/// Configures the normalizer to strip all punctuation marks from the text.
pub fn without_punctuation(normalizer: Normalizer) -> Normalizer {
  Normalizer(..normalizer, remove_punctuation: True, replace_punctuation_with_space: False)
}

/// Configures the normalizer to replace punctuation marks with spaces.
pub fn with_punctuation_as_space(normalizer: Normalizer) -> Normalizer {
  Normalizer(..normalizer, replace_punctuation_with_space: True, remove_punctuation: False)
}

fn is_punctuation(char: String) -> Bool {
  case char {
    "!" | "\"" | "#" | "$" | "%" | "&" | "'" | "(" | ")" | "*" | "+" | "," | "-" | "." | "/" |
    ":" | ";" | "<" | "=" | ">" | "?" | "@" | "[" | "\\" | "]" | "^" | "_" | "`" | "{" | "|" |
    "}" | "~" | "“" | "”" | "‘" | "’" | "—" | "–" -> True
    _ -> False
  }
}

fn is_whitespace(char: String) -> Bool {
  case char {
    " " | "\t" | "\n" | "\r" -> True
    _ -> False
  }
}

/// Applies the normalizer pipeline to the input string.
pub fn apply(normalizer: Normalizer, input: String) -> String {
  let result = input
  
  // 1. Lowercase
  let result = case normalizer.lowercase {
    True -> string.lowercase(result)
    False -> result
  }

  // 2. Punctuation
  let result = case normalizer.remove_punctuation || normalizer.replace_punctuation_with_space {
    True -> {
      let graphemes = string.to_graphemes(result)
      let processed = list.map(graphemes, fn(g) {
        case is_punctuation(g) {
          True -> case normalizer.replace_punctuation_with_space {
            True -> " "
            False -> ""
          }
          False -> g
        }
      })
      string.join(processed, "")
    }
    False -> result
  }

  // 3. Trim
  let result = case normalizer.trim {
    True -> string.trim(result)
    False -> result
  }

  // 4. Collapse whitespace
  let result = case normalizer.collapse_whitespace {
    True -> {
      let graphemes = string.to_graphemes(result)
      let #(acc, _) = list.fold(graphemes, #([], False), fn(state, g) {
        let #(list_acc, is_space_state) = state
        let current_is_space = is_whitespace(g)
        case current_is_space {
          True -> {
            case is_space_state {
              True -> #(list_acc, True)
              False -> #([ " ", ..list_acc ], True)
            }
          }
          False -> #([ g, ..list_acc ], False)
        }
      })
      string.join(list.reverse(acc), "")
    }
    False -> result
  }

  result
}

/// A preset performing lowercase mapping, trimming, punctuation stripping, and collapsing spaces.
pub fn basic(input: String) -> String {
  new()
  |> with_lowercase
  |> with_trim
  |> without_punctuation
  |> with_collapsed_whitespace
  |> apply(input)
}

/// A preset performing lowercase mapping, trimming, replacing punctuation with spaces, and collapsing spaces.
pub fn search_text(input: String) -> String {
  new()
  |> with_lowercase
  |> with_trim
  |> with_punctuation_as_space
  |> with_collapsed_whitespace
  |> apply(input)
  |> string.trim
}
