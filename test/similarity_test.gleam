import gleeunit/should
import starfuzz/similarity
import starfuzz_test_helpers as helpers

pub fn levenshtein_similarity_test() {
  let sim = similarity.levenshtein("kitten", "sitting")
  helpers.assert_float_close(sim, 0.57142857, 0.00001)

  similarity.levenshtein("", "") |> should.equal(1.0)
  similarity.levenshtein("yo", "yo") |> should.equal(1.0)
  similarity.levenshtein("yo", "") |> should.equal(0.0)

  // Unicode/Accents test
  let sim_accent = similarity.levenshtein("café", "cafe")
  helpers.assert_float_close(sim_accent, 0.75, 0.00001)
}

pub fn jaro_test() {
  let sim = similarity.jaro("martha", "marhta")
  helpers.assert_float_close(sim, 0.944444, 0.00001)

  let sim2 = similarity.jaro("dwayne", "duane")
  helpers.assert_float_close(sim2, 0.822222, 0.00001)

  similarity.jaro("", "") |> should.equal(1.0)
  similarity.jaro("a", "") |> should.equal(0.0)
}

pub fn jaro_winkler_test() {
  let sim = similarity.jaro_winkler("cheeseburger", "cheese fries")
  helpers.assert_float_close(sim, 0.866666, 0.0001)

  let sim2 = similarity.jaro_winkler("dwayne", "duane")
  helpers.assert_float_close(sim2, 0.84, 0.01)

  similarity.jaro_winkler("", "") |> should.equal(1.0)
}

pub fn dice_test() {
  similarity.dice(["a", "b"], ["a", "b"]) |> should.equal(1.0)
  similarity.dice(["a", "b"], ["a", "c"]) |> should.equal(0.5)
  similarity.dice([], []) |> should.equal(1.0)
}

pub fn jaccard_test() {
  similarity.jaccard(["a", "b"], ["a", "b"]) |> should.equal(1.0)
  let sim = similarity.jaccard(["a", "b"], ["a", "c"])
  helpers.assert_float_close(sim, 0.333333, 0.00001)
  similarity.jaccard([], []) |> should.equal(1.0)
}

pub fn cosine_test() {
  let sim = similarity.cosine(["a", "b"], ["a", "b"])
  helpers.assert_float_close(sim, 1.0, 0.00001)
  let sim2 = similarity.cosine(["a", "b"], ["a", "c"])
  helpers.assert_float_close(sim2, 0.5, 0.00001)
  similarity.cosine([], []) |> should.equal(1.0)
}
