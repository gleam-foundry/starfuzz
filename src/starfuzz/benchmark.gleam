//// A module providing performance benchmarking capabilities.
//// Compares execution speeds of different similarity algorithms over a suite of test cases
//// with target-independent millisecond timing.

import gleam/list

/// Returns the current system epoch time in milliseconds.
/// Implemented via native Erlang and JavaScript FFI.
@external(erlang, "starfuzz_erl_ffi", "now")
@external(javascript, "../starfuzz_js_ffi.mjs", "now")
pub fn now() -> Int

/// A benchmark test case containing two strings to compare.
pub type Case {
  Case(
    name: String,
    left: String,
    right: String,
  )
}

/// A named algorithm to be timed during the benchmark.
pub type Algorithm {
  Algorithm(
    name: String,
    run: fn(String, String) -> Float,
  )
}

/// The measured execution result of a single algorithm over a specific case.
pub type BenchmarkResult {
  BenchmarkResult(
    algorithm_name: String,
    case_name: String,
    iterations: Int,
    elapsed_ms: Int,
  )
}

/// An immutable benchmark suite configuration builder.
pub type BenchmarkBuilder {
  BenchmarkBuilder(
    algorithms: List(Algorithm),
    cases: List(Case),
    iterations: Int,
  )
}

/// Creates a new BenchmarkBuilder with 1000 default iterations and no algorithms or cases.
pub fn new() -> BenchmarkBuilder {
  BenchmarkBuilder(
    algorithms: [],
    cases: [],
    iterations: 1000,
  )
}

/// Adds a named similarity algorithm to the suite.
pub fn add_algorithm(builder: BenchmarkBuilder, name: String, run: fn(String, String) -> Float) -> BenchmarkBuilder {
  BenchmarkBuilder(..builder, algorithms: [Algorithm(name, run), ..builder.algorithms])
}

/// Adds a list of test cases to the suite.
pub fn add_cases(builder: BenchmarkBuilder, cases: List(Case)) -> BenchmarkBuilder {
  BenchmarkBuilder(..builder, cases: list.append(builder.cases, cases))
}

/// Configures the number of iterations to execute for each test.
pub fn with_iterations(builder: BenchmarkBuilder, iterations: Int) -> BenchmarkBuilder {
  BenchmarkBuilder(..builder, iterations: iterations)
}

fn run_iterations(run_fn: fn(String, String) -> Float, left: String, right: String, count: Int) -> Nil {
  case count <= 0 {
    True -> Nil
    False -> {
      let _ = run_fn(left, right)
      run_iterations(run_fn, left, right, count - 1)
    }
  }
}

/// Runs the benchmark suite and returns the aggregated timing results.
pub fn run(builder: BenchmarkBuilder) -> List(BenchmarkResult) {
  list.flat_map(builder.cases, fn(case_item) {
    list.map(builder.algorithms, fn(alg) {
      let start = now()
      run_iterations(alg.run, case_item.left, case_item.right, builder.iterations)
      let end = now()
      BenchmarkResult(
        algorithm_name: alg.name,
        case_name: case_item.name,
        iterations: builder.iterations,
        elapsed_ms: end - start,
      )
    })
  })
}
