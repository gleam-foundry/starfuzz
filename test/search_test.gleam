import gleeunit/should
import starfuzz/search
import starfuzz/similarity
import starfuzz/normalize

pub fn search_strings_test() {
  let candidates = ["aple", "apple", "peach"]
  let matches = search.strings("apple", candidates)

  // Under normalized Levenshtein:
  // "apple" vs "apple" -> 1.0
  // "aple" vs "apple" -> 4/5 = 0.8
  // "peach" vs "apple" -> very low
  case matches {
    [m1, m2, _] -> {
      m1.candidate |> should.equal("apple")
      m1.score |> should.equal(1.0)
      m1.index |> should.equal(1)

      m2.candidate |> should.equal("aple")
      should.be_true(m2.score >. 0.79)
      m2.index |> should.equal(0)
    }
    _ -> should.fail()
  }
}

type Song {
  Song(title: String, artist: String)
}

pub fn search_builder_test() {
  let songs = [
    Song("Fear of the Dark (2015 Remaster)", "Iron Maiden"),
    Song("Fear of the Dark", "Graveworm"),
    Song("Fear Of The Dark", "Iron Maiden Tribute"),
  ]

  let normalizer = normalize.new()
    |> normalize.with_lowercase
    |> normalize.with_trim
    |> normalize.with_collapsed_whitespace

  let builder = search.new(songs, fn(s: Song) { s.title })
    |> search.using(similarity.jaro_winkler)
    |> search.with_normalizer(normalizer)
    |> search.with_minimum_score(0.8)
    |> search.with_limit(2)

  let matches = search.run(builder, "  Fear of the Dark  ")

  // The matches should be limited to 2 and ordered by score descending
  list_length(matches) |> should.equal(2)

  case matches {
    [m1, m2] -> {
      // "Fear of the Dark" vs "fear of the dark" -> 1.0 (exact match under normalizer)
      m1.candidate.artist |> should.equal("Graveworm")
      m1.score |> should.equal(1.0)

      // The next one should be Tribute or Remaster
      should.be_true(m2.score >. 0.8)
    }
    _ -> should.fail()
  }
}

fn list_length(l: List(a)) -> Int {
  // standard helper
  case l {
    [] -> 0
    [_, ..t] -> 1 + list_length(t)
  }
}
