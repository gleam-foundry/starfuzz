import gleeunit/should
import starfuzz/benchmark
import starfuzz/similarity

pub fn benchmark_test() {
  let cases = [
    benchmark.Case("short", "kitten", "sitting"),
    benchmark.Case("medium", "dwayne", "duane"),
  ]

  let suite = benchmark.new()
    |> benchmark.add_algorithm("jaro", similarity.jaro)
    |> benchmark.add_algorithm("levenshtein", similarity.levenshtein)
    |> benchmark.add_cases(cases)
    |> benchmark.with_iterations(100)

  let results = benchmark.run(suite)
  // There are 2 algorithms and 2 cases, so 4 results
  list_length(results) |> should.equal(4)

  // Verify fields of the first result
  let assert Ok(r1) = first_result(results)
  should.be_true(r1.iterations == 100)
  should.be_true(r1.elapsed_ms >= 0)
}

fn list_length(l: List(a)) -> Int {
  case l {
    [] -> 0
    [_, ..t] -> 1 + list_length(t)
  }
}

fn first_result(l: List(benchmark.BenchmarkResult)) -> Result(benchmark.BenchmarkResult, Nil) {
  case l {
    [h, ..] -> Ok(h)
    [] -> Error(Nil)
  }
}
