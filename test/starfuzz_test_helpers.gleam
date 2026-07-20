import gleeunit/should

pub fn abs(x: Float) -> Float {
  case x <. 0.0 {
    True -> 0.0 -. x
    False -> x
  }
}

pub fn assert_float_close(actual: Float, expected: Float, tolerance: Float) -> Nil {
  should.be_true(abs(actual -. expected) <. tolerance)
}
