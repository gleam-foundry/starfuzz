import gleeunit/should
import starfuzz/normalize

pub fn normalize_builder_test() {
  let normalizer = normalize.new()
    |> normalize.with_lowercase
    |> normalize.with_trim
    |> normalize.with_collapsed_whitespace

  normalizer
  |> normalize.apply("  Fear OF the Dark!  ")
  |> should.equal("fear of the dark!")

  // Unicode casing under normalizer
  normalizer
  |> normalize.apply("  CAFÉ  ")
  |> should.equal("café")
}

pub fn normalize_punctuation_remove_test() {
  normalize.new()
  |> normalize.without_punctuation
  |> normalize.apply("Hello, World! #1...")
  |> should.equal("Hello World 1")
}

pub fn normalize_punctuation_space_test() {
  normalize.new()
  |> normalize.with_punctuation_as_space
  |> normalize.apply("Hello, World! #1...")
  |> should.equal("Hello  World   1   ")
}

pub fn normalize_basic_preset_test() {
  normalize.basic("  Fear OF the Dark!  ")
  |> should.equal("fear of the dark")

  // Unicode basic preset
  normalize.basic("  CAFÉ!  ")
  |> should.equal("café")
}

pub fn normalize_search_text_preset_test() {
  normalize.search_text("  Fear - OF the... Dark!  ")
  |> should.equal("fear of the dark")
}
