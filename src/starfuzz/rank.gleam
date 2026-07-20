//// A module providing ranking and composite scoring capabilities.
//// Multiple scoring signals can be combined with weights into a single score,
//// with automatic weight normalization and stable tie-breaking descending sorting.

import gleam/list
import gleam/option.{type Option, None, Some}
import gleam/order.{Lt, Gt}

/// Represents ranking computation errors.
pub type RankError {
  /// Returned when the sum of all weights equals zero (cannot normalize).
  ZeroWeightSum
  /// Returned when a signal has a negative weight (weights must be positive).
  NegativeWeight(String)
}

/// A component score result for a single named signal.
pub type ComponentScore {
  ComponentScore(
    name: String,
    score: Float,
    weight: Float,
  )
}

/// A candidate ranked with its combined score and contributing component scores.
pub type Ranking(candidate) {
  Ranking(
    candidate: candidate,
    score: Float,
    components: List(ComponentScore),
  )
}

/// Combines a list of component scores using a weighted average.
/// Auto-normalizes weights: `sum(score * weight) / sum(weight)`.
pub fn combine(components: List(ComponentScore)) -> Result(Float, RankError) {
  let check = list.fold(components, Ok(#(0.0, 0.0)), fn(acc, comp) {
    case acc {
      Error(e) -> Error(e)
      Ok(#(sum_weighted, sum_weight)) -> {
        case comp.weight <. 0.0 {
          True -> Error(NegativeWeight(comp.name))
          False -> Ok(#(sum_weighted +. comp.score *. comp.weight, sum_weight +. comp.weight))
        }
      }
    }
  })

  case check {
    Error(e) -> Error(e)
    Ok(#(sum_weighted, sum_weight)) -> {
      case sum_weight == 0.0 {
        True -> Error(ZeroWeightSum)
        False -> Ok(sum_weighted /. sum_weight)
      }
    }
  }
}

/// A function to compute a similarity score for a candidate.
pub type Scorer(candidate) = fn(candidate) -> Float

/// A named scoring signal with its relative weight and scoring function.
pub type Signal(candidate) {
  Signal(
    name: String,
    weight: Float,
    scorer: Scorer(candidate),
  )
}

/// An immutable ranking builder configuration.
pub type RankBuilder(candidate) {
  RankBuilder(
    signals: List(Signal(candidate)),
    min_score: Float,
    limit: Option(Int),
  )
}

/// Creates a new default RankBuilder with no signals, min score of 0.0, and no limit.
pub fn builder() -> RankBuilder(candidate) {
  RankBuilder(
    signals: [],
    min_score: 0.0,
    limit: None,
  )
}

/// Adds a named scoring signal with its weight and scorer callback.
pub fn add_signal(builder: RankBuilder(candidate), name: String, weight: Float, scorer: Scorer(candidate)) -> RankBuilder(candidate) {
  RankBuilder(..builder, signals: [Signal(name, weight, scorer), ..builder.signals])
}

/// Configures the minimum combined score threshold. Rankings below this are discarded.
pub fn with_minimum_score(builder: RankBuilder(candidate), min_score: Float) -> RankBuilder(candidate) {
  RankBuilder(..builder, min_score: min_score)
}

/// Configures a limit on the number of returned rankings.
pub fn with_limit(builder: RankBuilder(candidate), limit: Int) -> RankBuilder(candidate) {
  RankBuilder(..builder, limit: Some(limit))
}

/// Calculates combined rankings for a list of candidates.
/// Returns ranked items sorted descending by combined score, with index-based stable sorting.
pub fn calculate(builder: RankBuilder(candidate), candidates: List(candidate)) -> Result(List(Ranking(candidate)), RankError) {
  let result = list.fold(candidates, Ok([]), fn(acc_state, candidate) {
    case acc_state {
      Error(e) -> Error(e)
      Ok(acc) -> {
        let components_res = list.fold(builder.signals, Ok([]), fn(comp_acc_state, signal) {
          case comp_acc_state {
            Error(e) -> Error(e)
            Ok(comp_acc) -> {
              case signal.weight <. 0.0 {
                True -> Error(NegativeWeight(signal.name))
                False -> {
                  let score = signal.scorer(candidate)
                  Ok([ComponentScore(name: signal.name, score: score, weight: signal.weight), ..comp_acc])
                }
              }
            }
          }
        })
        
        case components_res {
          Error(e) -> Error(e)
          Ok(components) -> {
            case combine(components) {
              Error(e) -> Error(e)
              Ok(score) -> {
                case score >=. builder.min_score {
                  True -> Ok([Ranking(candidate: candidate, score: score, components: components), ..acc])
                  False -> Ok(acc)
                }
              }
            }
          }
        }
      }
    }
  })

  case result {
    Error(e) -> Error(e)
    Ok(rankings) -> {
      let indexed = list.index_map(list.reverse(rankings), fn(r, i) { #(r, i) })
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
      
      let ranked = list.map(sorted, fn(x) { x.0 })
      
      case builder.limit {
        Some(l) -> Ok(list.take(ranked, l))
        None -> Ok(ranked)
      }
    }
  }
}
