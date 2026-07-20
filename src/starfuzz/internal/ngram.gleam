//// Internal helper module for generating sliding window n-grams.

import gleam/list

/// Generates a list of sliding window segments of size `n` from the input items list.
/// Returns `Error(Nil)` if `n` is less than or equal to 0.
pub fn ngrams(items: List(a), n: Int) -> Result(List(List(a)), Nil) {
  case n <= 0 {
    True -> Error(Nil)
    False -> Ok(list.window(items, n))
  }
}
