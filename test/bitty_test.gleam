import bitty
import gleam/list
import gleam/string
import gleeunit

pub fn main() -> Nil {
  gleeunit.main()
}

fn test_encoding_then_decoding(list: List(a), value_type: String) {
  list.each(list, fn(value) {
    let assert Ok(encoded) = bitty.encode(value)
      as {
        "expected to encode " <> value_type <> ": " <> string.inspect(value)
      }
    let assert Ok(#(decoded, _size)) = bitty.decode(encoded)
      as {
        "expected to decode " <> value_type <> ": " <> string.inspect(value)
      }
    assert decoded == value
      as {
        "encoded then decoded " <> value_type <> " should equal original value"
      }
  })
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
  test_encoding_then_decoding(["hi", "a longer string", long_str], "String")
}

pub fn bool_encode_test() {
  assert bitty.encode(True) == Ok(<<1:size(3), 1:size(5)>>)

  assert bitty.encode(False) == Ok(<<1:size(3), 0:size(5)>>)
}

pub fn bool_encode_then_decode_test() {
  test_encoding_then_decoding([True, False], "Bool")
}

pub fn int_encode_test() {
  assert bitty.encode(1) == Ok(<<2:size(3), 1:size(1), 1:size(4)>>)
  assert bitty.encode(2) == Ok(<<2:size(3), 1:size(1), 2:size(4)>>)
  assert bitty.encode(-2) == Ok(<<2:size(3), 1:size(1), -2:size(4)>>)
  assert bitty.encode(127)
    == Ok(<<2:size(3), 0:size(1), 1:size(4), 127:size(8)>>)
  assert bitty.encode(255)
    == Ok(<<2:size(3), 0:size(1), 2:size(4), 255:size(16)>>)
  assert bitty.encode(-200)
    == Ok(<<2:size(3), 0:size(1), 2:size(4), -200:size(16)>>)
  assert bitty.encode(300)
    == Ok(<<2:size(3), 0:size(1), 2:size(4), 300:size(16)>>)
}

pub fn int_encode_then_decode_test() {
  test_encoding_then_decoding([0, 1, 255, 400_000, -2, -34], "Int")
}

pub fn float_encode_test() {
  assert bitty.encode(0.05) == Ok(<<3:size(3), 0:size(5), 0.05>>)
  assert bitty.encode(-330.623) == Ok(<<3:size(3), 0:size(5), -330.623>>)
}

pub fn float_encode_then_decode_test() {
  test_encoding_then_decoding([0.0, -234.12, 0.003], "Float")
}

pub fn list_encode_test() {
  assert bitty.encode([]) == Ok(<<4:size(3), 1:size(1), 0:size(4)>>)
  assert bitty.encode([1])
    == Ok(<<
      4:size(3),
      1:size(1),
      1:size(4),
      // Int (1)
      2:size(3),
      1:size(1),
      1:size(4),
    >>)

  assert bitty.encode([1, 255])
    == Ok(<<
      4:size(3),
      1:size(1),
      4:size(4),
      // Int (1)
      2:size(3),
      1:size(1),
      1:size(4),
      // Int (255)
      2:size(3),
      0:size(1),
      2:size(4),
      255:size(16),
    >>)
}

pub fn list_encode_then_decode_test() {
  test_encoding_then_decoding(
    [[], [0], [2134, 1234, -234, 212, 534], [123_412], [-1, -2, -3]],
    "List(Int)",
  )

  test_encoding_then_decoding(
    [[""], ["", "", ""], ["hi", "hey", "", "longer string to split tag"]],
    "List(String)",
  )

  test_encoding_then_decoding(
    [[[]], [[], [12, 32]], [[1234], [-1234]]],
    "List(List(Int))",
  )
}
