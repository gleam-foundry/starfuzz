import gleeunit/should
import starfuzz/rank
import starfuzz/similarity
import starfuzz_test_helpers as helpers

pub fn rank_combine_test() {
  let components = [
    rank.ComponentScore("title", 1.0, 0.6),
    rank.ComponentScore("artist", 0.8, 0.4),
  ]

  let res = rank.combine(components)
  should.be_ok(res)
  let assert Ok(score) = res
  helpers.assert_float_close(score, 0.92, 0.00001)

  let components2 = [
    rank.ComponentScore("title", 1.0, 6.0),
    rank.ComponentScore("artist", 0.8, 4.0),
  ]
  let res2 = rank.combine(components2)
  should.be_ok(res2)
  let assert Ok(score2) = res2
  helpers.assert_float_close(score2, 0.92, 0.00001)
}

pub fn rank_combine_error_test() {
  let zero_weight = [
    rank.ComponentScore("title", 1.0, 0.0),
    rank.ComponentScore("artist", 0.8, 0.0),
  ]
  rank.combine(zero_weight) |> should.equal(Error(rank.ZeroWeightSum))

  let negative_weight = [
    rank.ComponentScore("title", 1.0, -0.5),
  ]
  rank.combine(negative_weight) |> should.equal(Error(rank.NegativeWeight("title")))
}

type Song {
  Song(title: String, artist: String)
}

pub fn rank_builder_test() {
  let songs = [
    Song("Fear of the Dark", "Iron Maiden"),
    Song("Fear of the Dark", "Graveworm"),
  ]

  let query = Song("Fear of the Dark", "Iron Maiden")

  let builder = rank.builder()
    |> rank.add_signal("title", 0.7, fn(s: Song) {
      similarity.jaro(query.title, s.title)
    })
    |> rank.add_signal("artist", 0.3, fn(s: Song) {
      similarity.jaro(query.artist, s.artist)
    })
    |> rank.with_limit(1)

  let rankings_res = rank.calculate(builder, songs)
  should.be_ok(rankings_res)
  let assert Ok(rankings) = rankings_res

  case rankings {
    [m1] -> {
      m1.candidate.artist |> should.equal("Iron Maiden")
      m1.score |> should.equal(1.0)
      case m1.components {
        [c_title, c_artist] -> {
          c_title.name |> should.equal("title")
          c_title.score |> should.equal(1.0)
          c_title.weight |> should.equal(0.7)

          c_artist.name |> should.equal("artist")
          c_artist.score |> should.equal(1.0)
          c_artist.weight |> should.equal(0.3)
        }
        _ -> should.fail()
      }
    }
    _ -> should.fail()
  }
}

pub fn rank_stable_sorting_test() {
  let songs = [
    Song("Fear of the Dark", "Iron Maiden"),
    Song("Fear of the Dark", "Graveworm"),
    Song("Fear of the Dark", "Nightwish"),
  ]

  let builder = rank.builder()
    |> rank.add_signal("title", 1.0, fn(_s: Song) { 1.0 })

  let rankings_res = rank.calculate(builder, songs)
  should.be_ok(rankings_res)
  let assert Ok(rankings) = rankings_res

  // Assert exact stable ordering is preserved: Iron Maiden -> Graveworm -> Nightwish
  case rankings {
    [r1, r2, r3] -> {
      r1.candidate.artist |> should.equal("Iron Maiden")
      r2.candidate.artist |> should.equal("Graveworm")
      r3.candidate.artist |> should.equal("Nightwish")
    }
    _ -> should.fail()
  }
}
