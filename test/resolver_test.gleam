import gleeunit/should
import starfuzz/resolver
import starfuzz/similarity
import starfuzz/rank

type Song {
  Song(title: String, artist: String, album: String)
}

pub fn resolver_test() {
  let songs = [
    Song("Fear of the Dark (2015 Remaster)", "Iron Maiden", "Fear of the Dark"),
    Song("Fear of the Dark", "Graveworm", "Scourge of Malice"),
    Song("Fear Of The Dark", "Iron Maiden Tribute", "Unknown"),
    Song("Run to the Hills", "Graveworm", "The Number of the Beast"),
  ]

  let query = Song("Fear of the Dark", "Iron Maiden", "Fear of the Dark")

  let song_resolver = resolver.new(fn(q: Song, c: Song) {
    [
      resolver.component("title", 0.6, similarity.jaro_winkler(q.title, c.title)),
      resolver.component("artist", 0.3, similarity.jaro_winkler(q.artist, c.artist)),
      resolver.component("album", 0.1, similarity.jaro_winkler(q.album, c.album)),
    ]
  })
  |> resolver.with_threshold(0.7)
  |> resolver.with_confidence_thresholds(0.75, 0.9)

  let res_result = resolver.resolve(song_resolver, query, songs)
  should.be_ok(res_result)
  let assert Ok(resolutions) = res_result

  case resolutions {
    [r1, r2, r3, r4] -> {
      r1.candidate.artist |> should.equal("Iron Maiden")
      r1.candidate.title |> should.equal("Fear of the Dark (2015 Remaster)")
      r1.matched |> should.equal(True)
      r1.confidence |> should.equal(resolver.High)
      should.be_true(r1.score >. 0.9)

      r2.candidate.artist |> should.equal("Iron Maiden Tribute")
      r2.matched |> should.equal(True)
      r2.confidence |> should.equal(resolver.Medium)

      r3.candidate.artist |> should.equal("Graveworm")
      r3.matched |> should.equal(True)
      r3.confidence |> should.equal(resolver.Medium)
      
      r4.candidate.title |> should.equal("Run to the Hills")
      r4.matched |> should.equal(False)
      r4.confidence |> should.equal(resolver.Low)
    }
    _ -> should.fail()
  }
}

pub fn resolver_zero_weight_error_test() {
  let songs = [Song("A", "B", "C")]
  let query = Song("A", "B", "C")
  
  let song_resolver = resolver.new(fn(_q, _c) {
    [
      resolver.component("title", 0.0, 1.0),
      resolver.component("artist", 0.0, 1.0),
    ]
  })
  
  resolver.resolve(song_resolver, query, songs)
  |> should.equal(Error(rank.ZeroWeightSum))
}

pub fn resolver_negative_weight_error_test() {
  let songs = [Song("A", "B", "C")]
  let query = Song("A", "B", "C")
  
  let song_resolver = resolver.new(fn(_q, _c) {
    [
      resolver.component("title", -0.5, 1.0),
    ]
  })
  
  resolver.resolve(song_resolver, query, songs)
  |> should.equal(Error(rank.NegativeWeight("title")))
}
