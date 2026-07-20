import gleeunit/should
import starfuzz/tokenize

pub fn tokenize_characters_test() {
  tokenize.characters("gleam")
  |> should.equal(["g", "l", "e", "a", "m"])

  // Accents and emojis unicode tests
  tokenize.characters("café")
  |> should.equal(["c", "a", "f", "é"])

  tokenize.characters("👨‍👩‍👧‍👦")
  |> should.equal(["👨‍👩‍👧‍👦"])
}

pub fn tokenize_words_test() {
  tokenize.words("Fear of the Dark")
  |> should.equal(["Fear", "of", "the", "Dark"])

  tokenize.words("  tabs\tand\nnewlines  ")
  |> should.equal(["tabs", "and", "newlines"])

  // Unicode words
  tokenize.words("café y café")
  |> should.equal(["café", "y", "café"])
}

pub fn tokenize_character_ngrams_test() {
  tokenize.character_ngrams("gleam", 2)
  |> should.equal(Ok(["gl", "le", "ea", "am"]))

  tokenize.character_ngrams("gleam", 3)
  |> should.equal(Ok(["gle", "lea", "eam"]))

  tokenize.character_ngrams("gleam", 0)
  |> should.equal(Error(tokenize.InvalidN(0)))

  tokenize.character_ngrams("gleam", -1)
  |> should.equal(Error(tokenize.InvalidN(-1)))

  // Accents character n-grams
  tokenize.character_ngrams("café", 2)
  |> should.equal(Ok(["ca", "af", "fé"]))
}

pub fn tokenize_word_ngrams_test() {
  let text = "Fear of the Dark"
  tokenize.word_ngrams(text, 2)
  |> should.equal(Ok([
    ["Fear", "of"],
    ["of", "the"],
    ["the", "Dark"]
  ]))

  tokenize.word_ngrams(text, 3)
  |> should.equal(Ok([
    ["Fear", "of", "the"],
    ["of", "the", "Dark"]
  ]))

  tokenize.word_ngrams(text, 0)
  |> should.equal(Error(tokenize.InvalidN(0)))
}
