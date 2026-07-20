//// A module providing declarative entity resolution matching capabilities.
//// Structured records can be compared using weighted components, outputting matched status
//// and confidence levels (High, Medium, Low) for each candidate.

import gleam/list
import gleam/order.{Lt, Gt}
import starfuzz/rank.{type ComponentScore, type RankError, ComponentScore}

/// Represents the matching confidence category.
pub type Confidence {
  High
  Medium
  Low
}

/// A resolved entity match result.
pub type Resolution(candidate) {
  Resolution(
    candidate: candidate,
    score: Float,
    components: List(ComponentScore),
    confidence: Confidence,
    matched: Bool,
  )
}

/// An entity resolver configuration matching a query to candidates.
pub type Resolver(query, candidate) {
  Resolver(
    scorer: fn(query, candidate) -> List(ComponentScore),
    threshold: Float,
    confidence_thresholds: #(Float, Float),
  )
}

/// Creates a new Resolver with a composite scoring function.
/// Defaults to a threshold of 0.7, medium confidence at 0.75, and high confidence at 0.9.
pub fn new(scorer: fn(query, candidate) -> List(ComponentScore)) -> Resolver(query, candidate) {
  Resolver(
    scorer: scorer,
    threshold: 0.7,
    confidence_thresholds: #(0.75, 0.9),
  )
}

/// Configures the minimum score threshold to consider a record "matched".
pub fn with_threshold(resolver: Resolver(q, c), threshold: Float) -> Resolver(q, c) {
  Resolver(..resolver, threshold: threshold)
}

/// Configures the thresholds for Medium and High confidence tiers.
pub fn with_confidence_thresholds(resolver: Resolver(q, c), medium: Float, high: Float) -> Resolver(q, c) {
  Resolver(..resolver, confidence_thresholds: #(medium, high))
}

/// Helper function to construct a ComponentScore inside the resolver scorer.
pub fn component(name: String, weight: Float, score: Float) -> ComponentScore {
  ComponentScore(name, score, weight)
}

/// Resolves a query entity against a list of candidates.
/// Returns resolution records sorted descending by composite score, with stable ordering.
pub fn resolve(
  resolver: Resolver(query, candidate),
  query: query,
  candidates: List(candidate)
) -> Result(List(Resolution(candidate)), RankError) {
  let candidates_indexed = list.index_map(candidates, fn(c, i) { #(c, i) })
  
  let result = list.fold(candidates_indexed, Ok([]), fn(acc_state, item) {
    case acc_state {
      Error(e) -> Error(e)
      Ok(acc) -> {
        let #(candidate, _) = item
        let components = resolver.scorer(query, candidate)
        case rank.combine(components) {
          Error(e) -> Error(e)
          Ok(score) -> {
            let matched = score >=. resolver.threshold
            let #(med_th, high_th) = resolver.confidence_thresholds
            let confidence = case score >=. high_th {
              True -> High
              False -> {
                case score >=. med_th {
                  True -> Medium
                  False -> Low
                }
              }
            }
            Ok([Resolution(
              candidate: candidate,
              score: score,
              components: components,
              confidence: confidence,
              matched: matched,
            ), ..acc])
          }
        }
      }
    }
  })

  case result {
    Error(e) -> Error(e)
    Ok(resolutions) -> {
      let indexed = list.index_map(list.reverse(resolutions), fn(r, idx) { #(r, idx) })
      let sorted = list.sort(indexed, fn(a, b) {
        case a.0.score >. b.0.score {
          True -> Lt
          False -> {
            case a.0.score <. b.0.score {
              True -> Gt
              False -> {
                case a.1 < b.1 {
                  True -> Lt
                  False -> Gt
                }
              }
            }
          }
        }
      })
      Ok(list.map(sorted, fn(x) { x.0 }))
    }
  }
}
