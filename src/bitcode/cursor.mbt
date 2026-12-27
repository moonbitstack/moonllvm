// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Bit-level cursor backed by `@moonvar/slice` bytes with safety bounds.
pub struct BitCursor {
  data : @slice.MutByteSlice
  mut pos : Int32
  max_bits : Int32
}

///|
pub fn BitCursor::from_bytes(data : Bytes) -> BitCursor {
  let slice = @slice.MutByteSlice::from_bytes(data[:])
  { data: slice, pos: 0, max_bits: data.length() * 8, }
}

///|
pub fn BitCursor::bit_pos(self : BitCursor) -> Int32 {
  self.pos
}

///|
pub fn BitCursor::read_bits(
  self : BitCursor,
  num_bits : Int32,
) -> UInt64 raise BitError {
  if num_bits <= 0 {
    return 0UL
  }
  if self.pos + num_bits > self.max_bits {
    raise Refused("bitstream truncated at bit \{self.pos}")
  }
  let mut result = 0UL
  for i in 0..<num_bits {
    let byte_idx = self.pos / 8
    let bit_idx = self.pos % 8
    let b = self.data.at(byte_idx).to_int().to_uint64()
    let bit = (b >> bit_idx) & 1UL
    result = result | (bit << i)
    self.pos = self.pos + 1
  }
  result
}

///|
pub fn BitCursor::read_vbr(
  self : BitCursor,
  width : Int32,
) -> UInt64 raise BitError {
  let w = if width < 2 { 2 } else { width }
  let high = 1UL << (w - 1)
  let mask = high - 1UL
  let mut result = 0UL
  let mut shift = 0
  while shift < 64 {
    let piece = self.read_bits(w)
    result = result | ((piece & mask) << shift)
    if (piece & high) == 0UL {
      return result
    }
    shift = shift + (w - 1)
  }
  raise Refused("VBR overflow in bitstream")
}

///|
pub fn BitCursor::align_32(self : BitCursor) -> Unit raise BitError {
  let target = align_to_32bits(self.pos)
  if target > self.max_bits {
    raise Refused("truncated aligning to 32-bit boundary")
  }
  self.pos = target
}

///|
pub impl BitStream for BitCursor with fn read_bits(self, n) {
  self.read_bits(n)
}

///|
pub impl BitStream for BitCursor with fn write_bits(_self, _v, _n) {
  ()
}

///|
pub impl BitStream for BitCursor with fn bit_pos(self) {
  self.bit_pos()
}
