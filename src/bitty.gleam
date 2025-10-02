import gleam/bit_array
import gleam/dynamic
import gleam/dynamic/decode
import gleam/float
import gleam/int
import gleam/result
import gleam_community/maths

const string_tag = 0

const bool_tag = 1

const int_tag = 2

const float_tag = 3

const do_inline_size = 1

const do_not_inline_size = 0

pub type EncodeError {
  ClassificationError
  ValueError
}

pub fn encode(value: a) -> Result(BitArray, EncodeError) {
  let dynamic_value = to_dynamic(value)
  case dynamic.classify(dynamic_value) {
    "String" -> {
      use str <- result.try(
        decode.run(dynamic_value, decode.string)
        |> result.replace_error(ValueError),
      )
      bit_array.from_string(str)
      |> tag_bit_array(string_tag, _)
      |> Ok()
    }
    "Bool" -> {
      use bool <- result.try(
        decode.run(dynamic_value, decode.bool)
        |> result.replace_error(ValueError),
      )
      let bool_value = case bool {
        True -> 1
        False -> 0
      }
      Ok(<<bool_tag:size(3), bool_value:size(5)>>)
    }
    "Float" -> {
      use float <- result.try(
        decode.run(dynamic_value, decode.float)
        |> result.replace_error(ValueError),
      )
      Ok(<<float_tag:size(3), 0:size(5), float:float>>)
    }
    "Int" -> {
      use int <- result.try(
        decode.run(dynamic_value, decode.int)
        |> result.replace_error(ValueError),
      )
      let size = bits_needed_for_int(int) + 1
      // signed
      case size <= 4 {
        True -> Ok(<<int_tag:size(3), do_inline_size:size(1), int:size(4)>>)
        False -> {
          let bytes_needed = bytes_needed_for_bits(size)
          Ok(<<
            int_tag:size(3),
            do_not_inline_size:size(1),
            bytes_needed:size(4),
            int:size({ bytes_needed * 8 }),
          >>)
        }
      }
    }
    _ -> Error(ClassificationError)
  }
}

pub type DecodeError {
  UnexpectedEnd(start_byte: Int, length: Int)
  InvalidFormat
  UnexpectedData
  InvalidUtf8
}

pub fn decode(data: BitArray) -> Result(a, DecodeError) {
  use first_byte <- try_slice(data, 0, 1)
  case first_byte {
    <<0:size(3), inline_size:size(1), size:size(4)>> -> {
      let #(start_byte, length) = case inline_size {
        _ if inline_size == do_inline_size -> #(1, size)
        _ if inline_size == do_not_inline_size -> {
          let size_num_bytes = size
          let num_bits = size_num_bytes * 8

          let assert Ok(<<size:size(num_bits)>>) =
            bit_array.slice(data, 1, size_num_bytes)
          #(1 + size_num_bytes, size)
        }
        _ -> panic as "unreachable with 1 bit"
      }
      let assert Ok(result) = bit_array.slice(data, start_byte, length)
      bit_array.to_string(result)
      |> result.replace_error(InvalidUtf8)
      |> result.map(unsafe_coerce)
    }
    <<1:size(3), 0:size(5)>> -> Ok(unsafe_coerce(False))
    <<1:size(3), 1:size(5)>> -> Ok(unsafe_coerce(True))
    <<2:size(3), inline:size(1), value:size(4)>> -> {
      case inline {
        _ if inline == do_inline_size -> {
          let assert <<_:size(4), value:signed-size(4)>> = first_byte
          Ok(unsafe_coerce(value))
        }
        _ if inline == do_not_inline_size -> {
          let size_num_bytes = value
          let num_bits = size_num_bytes * 8

          let assert Ok(<<value:signed-size(num_bits)>>) =
            bit_array.slice(data, 1, size_num_bytes)
          Ok(unsafe_coerce(value))
        }
        _ -> panic as "unreachable with 1 bit"
      }
    }
    <<3:size(3), 0:size(5)>> -> {
      use float_bits <- try_slice(data, 1, 8)
      case float_bits {
        <<float:float>> -> Ok(unsafe_coerce(float))
        _ -> Error(UnexpectedData)
      }
    }
    _ -> Error(InvalidFormat)
  }
}

fn try_slice(
  bit_array: BitArray,
  start: Int,
  length: Int,
  apply: fn(BitArray) -> Result(a, DecodeError),
) -> Result(a, DecodeError) {
  case bit_array.slice(bit_array, start, length) {
    Ok(sliced) -> apply(sliced)
    Error(_) -> Error(UnexpectedEnd(start, length))
  }
}

fn bits_needed_for_int(int: Int) -> Int {
  let get_bits = fn(int) {
    let assert Ok(bits) =
      maths.logarithm_2(int.to_float(int))
      |> result.map(fn(bits) { float.truncate(bits) + 1 })
    bits
  }
  case int {
    0 -> 1
    _ if int < 0 -> int |> int.absolute_value() |> get_bits()
    _ -> get_bits(int)
  }
}

fn bytes_needed_for_bits(int: Int) -> Int {
  float.truncate(float.ceiling(int.to_float(int) /. 8.0))
}

fn tag_bit_array(tag: Int, bit_array: BitArray) {
  let size = bit_array.byte_size(bit_array)
  let required_bits = bits_needed_for_int(size)

  case required_bits <= 4 {
    True ->
      bit_array.append(
        <<tag:size(3), do_inline_size:size(1), size:size(4)>>,
        bit_array,
      )
    False -> {
      let required_bytes = bytes_needed_for_bits(required_bits)

      bit_array.append(
        <<
          tag:size(3),
          do_not_inline_size:size(1),
          required_bytes:size(4),
          size:size({ required_bytes * 8 }),
        >>,
        bit_array,
      )
    }
  }
}

@external(erlang, "bitty_ffi", "identity")
@external(javascript, "./bitty_ffi.mjs", "identity")
fn to_dynamic(_value: a) -> dynamic.Dynamic

@external(erlang, "bitty_ffi", "identity")
@external(javascript, "./bitty_ffi.mjs", "identity")
fn unsafe_coerce(_value: a) -> b
