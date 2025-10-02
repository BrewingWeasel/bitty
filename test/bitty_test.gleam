import bitty
import gleam/list
import gleam/string
import gleeunit

pub fn main() -> Nil {
  gleeunit.main()
}

pub fn string_encode_test() {
  assert bitty.encode("hi")
    == Ok(<<0:size(3), 1:size(1), 2:size(4), "hi":utf8>>)

  assert bitty.encode("ok but what if the text is actually long")
    == Ok(<<
      0:size(3),
      0:size(1),
      1:size(4),
      40:size(8),
      "ok but what if the text is actually long":utf8,
    >>)

  let long_str = string.repeat("a", 400)
  assert bitty.encode(long_str)
    == Ok(<<
      0:size(3),
      0:size(1),
      2:size(4),
      400:size(16),
      long_str:utf8,
    >>)
}

pub fn string_encode_then_decode_test() {
  let long_str = string.repeat("a", 400)
  let strings = ["hi", "a longer string", long_str]

  list.each(strings, fn(str) {
    let assert Ok(encoded) = bitty.encode(str)
    let assert Ok(decoded) = bitty.decode(encoded)
    assert decoded == str
  })
}

pub fn bool_encode_test() {
  assert bitty.encode(True) == Ok(<<1:size(3), 1:size(5)>>)

  assert bitty.encode(False) == Ok(<<1:size(3), 0:size(5)>>)
}

pub fn bool_encode_then_decode_test() {
  let bools = [True, False]

  list.each(bools, fn(str) {
    let assert Ok(encoded) = bitty.encode(str)
    let assert Ok(decoded) = bitty.decode(encoded)
    assert decoded == str
  })
}

pub fn int_encode_test() {
  assert bitty.encode(1) == Ok(<<2:size(3), 1:size(1), 1:size(4)>>)
  assert bitty.encode(2) == Ok(<<2:size(3), 1:size(1), 2:size(4)>>)
  assert bitty.encode(-2) == Ok(<<2:size(3), 1:size(1), -2:size(4)>>)
  assert bitty.encode(127) == Ok(<<2:size(3), 0:size(1), 1:size(4), 127:size(8)>>)
  assert bitty.encode(255) == Ok(<<2:size(3), 0:size(1), 2:size(4), 255:size(16)>>)
  assert bitty.encode(-200) == Ok(<<2:size(3), 0:size(1), 2:size(4), -200:size(16)>>)
  assert bitty.encode(300) == Ok(<<2:size(3), 0:size(1), 2:size(4), 300:size(16)>>)
}

pub fn int_encode_then_decode_test() {
  let ints = [0, 1, 255, 400000, -2, -34]

  list.each(ints, fn(int) {
    let assert Ok(encoded) = bitty.encode(int)
    let assert Ok(decoded) = bitty.decode(encoded)
    assert decoded == int
  })
}

pub fn float_encode_test() {
  assert bitty.encode(0.05) == Ok(<<3:size(3), 0:size(5), 0.05>>)
  assert bitty.encode(-330.623) == Ok(<<3:size(3), 0:size(5), -330.623>>)
}

pub fn float_encode_then_decode_test() {
  let floats = [0.0, -234.12, 0.003]

  list.each(floats, fn(float) {
    let assert Ok(encoded) = bitty.encode(float)
    let assert Ok(decoded) = bitty.decode(encoded)
    assert decoded == float
  })
}
