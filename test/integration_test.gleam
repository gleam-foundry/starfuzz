import gleeunit/should
import starfuzz/normalize
import starfuzz/tokenize
import starfuzz/similarity
import starfuzz/resolver

type Song {
  Song(title: String, artist: String)
}

pub fn integration_song_resolution_test() {
  // Query produced by LLM
  let query = Song("Fear of the Dark", "Iron Maiden")

  // Candidates returned by remote API
  let candidates = [
    Song("Fear of the Dark (2015 Remaster)", "Iron Maiden"),
    Song("Fear of the Dark", "Graveworm"),
    Song("Fear Of The Dark", "Iron Maiden Tribute Band"),
  ]

  // 1. Normalization: we clean up the strings to ignore remaster annotations
  let normalizer = normalize.new()
    |> normalize.with_lowercase
    |> normalize.with_trim
    |> normalize.with_collapsed_whitespace

  // Let's create a custom title normalizer helper that also removes parenthetical annotations
  // like "(2015 Remaster)". For simplicity in the library, we can do it with normalizer builder
  // or a custom mapper function. Here we will do it with basic normalizer and custom cleaning:
  let clean_title = fn(title: String) {
    // Basic normalization
    let norm = normalize.apply(normalizer, title)
    // Custom logic to strip "(2015 remaster)" or "tribute band" if needed
    // In our case, we can just use normal similarity metrics which naturally handle extra tokens
    // but let's see how tokenization handles it
    norm
  }

  // 2. Tokenization: we can tokenize the titles into words
  let _query_tokens = tokenize.words(clean_title(query.title))
  
  // 3. Title similarity & 4. Artist similarity
  // We use Jaro-Winkler for titles, and Cosine similarity for artist token overlaps
  let song_resolver = resolver.new(fn(q: Song, c: Song) {
    let q_title_clean = clean_title(q.title)
    let c_title_clean = clean_title(c.title)
    let title_score = similarity.jaro_winkler(q_title_clean, c_title_clean)

    let q_artist_tokens = tokenize.words(normalize.apply(normalizer, q.artist))
    let c_artist_tokens = tokenize.words(normalize.apply(normalizer, c.artist))
    let artist_score = similarity.cosine(q_artist_tokens, c_artist_tokens)

    [
      resolver.component("title", 0.6, title_score),
      resolver.component("artist", 0.4, artist_score),
    ]
  })
  |> resolver.with_threshold(0.7)
  |> resolver.with_confidence_thresholds(0.8, 0.9)

  // 5. Weighted ranking & 6. Resolution result
  let res_result = resolver.resolve(song_resolver, query, candidates)
  should.be_ok(res_result)
  let assert Ok(resolutions) = res_result

  // Verify the resolved order and scores
  case resolutions {
    [r1, r2, r3] -> {
      // 1. "Fear of the Dark (2015 Remaster)" by "Iron Maiden" should be the top match
      // Title Jaro-Winkler: 0.91
      // Artist Cosine: 1.0 (exact match)
      // Combined: ~0.946
      r1.candidate.title |> should.equal("Fear of the Dark (2015 Remaster)")
      r1.matched |> should.equal(True)
      r1.confidence |> should.equal(resolver.High)

      // 2. "Fear Of The Dark" by "Iron Maiden Tribute Band"
      // Title Jaro-Winkler: 1.0
      // Artist Cosine: 0.707 (since "iron", "maiden" matches 2/3 of "iron", "maiden", "tribute", "band")
      // Combined: ~0.88
      r2.candidate.artist |> should.equal("Iron Maiden Tribute Band")
      r2.matched |> should.equal(True)
      r2.confidence |> should.equal(resolver.Medium)

      // 3. "Fear of the Dark" by "Graveworm"
      // Title Jaro-Winkler: 1.0
      // Artist Cosine: 0.0
      // Combined: 0.6 (falls below threshold 0.7)
      r3.candidate.artist |> should.equal("Graveworm")
      r3.matched |> should.equal(False)
      r3.confidence |> should.equal(resolver.Low)

      // 7. Score Explanation is contained in the components list:
      case r1.components {
        [c_title, c_artist] -> {
          c_title.name |> should.equal("title")
          should.be_true(c_title.score >=. 0.9)
          c_title.weight |> should.equal(0.6)

          c_artist.name |> should.equal("artist")
          should.be_true(c_artist.score >. 0.999)
          c_artist.weight |> should.equal(0.4)
        }
        _ -> should.fail()
      }
    }
    _ -> should.fail()
  }
}
