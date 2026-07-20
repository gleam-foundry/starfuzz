import gleeunit/should
import starfuzz/distance

pub fn levenshtein_test() {
  distance.levenshtein("kitten", "sitting") |> should.equal(3)
  distance.levenshtein("abc", "") |> should.equal(3)
  distance.levenshtein("", "abc") |> should.equal(3)
  distance.levenshtein("", "") |> should.equal(0)
  distance.levenshtein("yo", "yo") |> should.equal(0)
  distance.levenshtein("a", "b") |> should.equal(1)

  // Unicode Accents test
  distance.levenshtein("café", "cafe") |> should.equal(1)

  // Unicode ZWJ Emojis test (each ZWJ emoji is 1 grapheme cluster)
  distance.levenshtein("👨‍👩‍👧‍👦", "👨‍👩‍👦") |> should.equal(1)
}

pub fn optimal_string_alignment_test() {
  distance.optimal_string_alignment("ab", "bca") |> should.equal(3)
  distance.optimal_string_alignment("ca", "ac") |> should.equal(1)
  distance.optimal_string_alignment("abc", "acb") |> should.equal(1)
  distance.optimal_string_alignment("abcde", "acbde") |> should.equal(1)
  distance.optimal_string_alignment("", "") |> should.equal(0)

  // Accents transposition
  distance.optimal_string_alignment("éà", "àé") |> should.equal(1)
}

pub fn longest_common_subsequence_test() {
  distance.longest_common_subsequence("kitten", "sitting") |> should.equal(4)
  distance.longest_common_subsequence("abc", "def") |> should.equal(0)
  distance.longest_common_subsequence("abc", "aec") |> should.equal(2)
  distance.longest_common_subsequence("", "") |> should.equal(0)

  // Accents subsequence
  distance.longest_common_subsequence("café", "aec") |> should.equal(1) // 'e' or 'é' doesn't match, 'a' matches
}

pub fn hamming_test() {
  distance.hamming("hamming", "hammers") |> should.equal(Ok(3))
  distance.hamming("hamming", "ham") |> should.equal(Error(distance.DifferentLengths))

  // Hamming on accents of equal grapheme length
  distance.hamming("café", "cafe") |> should.equal(Ok(1))
}
