// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Open trait for pluggable bit-level streams backing LLVM Bitcode containers.
pub(open) trait BitStream {
  fn read_bits(Self, Int32) -> UInt64 raise BitError
  fn write_bits(Self, UInt64, Int32) -> Unit
  fn bit_pos(Self) -> Int32
}

///|
pub(all) suberror BitError {
  Refused(String)
  Exceeded(String)
}

///|
pub impl Show for BitError with fn output(self, logger) {
  match self {
    Refused(m) => logger.write_string("Refused: \{m}")
    Exceeded(m) => logger.write_string("Exceeded: \{m}")
  }
}

///|
/// Standard LLVM Bitstream abbreviation IDs.
pub let abbrev_end_block : Int32 = 0

///|
pub let abbrev_enter_subblock : Int32 = 1

///|
pub let abbrev_define_abbrev : Int32 = 2

///|
pub let abbrev_unabbrev_record : Int32 = 3

///|
pub let abbrev_first_app : Int32 = 4

///|
/// LLVM Bitstream block IDs.
pub let block_info : Int32 = 0

///|
pub let block_module : Int32 = 8

///|
pub let block_paramattr : Int32 = 9

///|
pub let block_paramattr_group : Int32 = 10

///|
pub let block_constants : Int32 = 11

///|
pub let block_function : Int32 = 12

///|
pub let block_value_symtab : Int32 = 14

///|
pub let block_metadata : Int32 = 15

///|
pub let block_type_new : Int32 = 17

///|
pub let block_strtab : Int32 = 23

///|
/// Raw LLVM bitcode magic: `'B' 'C' 0xC0 0xDE`.
pub let bc_magic : Array[Byte] = [b'B', b'C', b'\xC0', b'\xDE']

///|
/// Darwin/clang bitcode wrapper header magic `0x0B17C0DE` (little-endian).
pub let bc_wrapper_magic : UInt32 = 0x0B17C0DEU

///|
/// Bitcode abbreviation operand encodings.
pub(all) enum AbbrevOp {
  Literal(UInt64)
  Fixed(Int32)
  Vbr(Int32)
  ArrayOp
  Char6
  Blob
}

///|
pub(all) struct BitCodeAbbrev {
  ops : Array[AbbrevOp]
}

///|
/// Round a bit offset up to the next 32-bit word boundary.
pub fn align_to_32bits(bit_pos : Int32) -> Int32 {
  let rem = bit_pos % 32
  if rem == 0 {
    bit_pos
  } else {
    bit_pos + (32 - rem)
  }
}

///|
/// Encode a 6-bit Char6 value per the LLVM Bitstream specification.
pub fn char6_encode(c : Char) -> Int32 {
  let code = c.to_int()
  if code >= 'a'.to_int() && code <= 'z'.to_int() {
    code - 'a'.to_int()
  } else if code >= 'A'.to_int() && code <= 'Z'.to_int() {
    code - 'A'.to_int() + 26
  } else if code >= '0'.to_int() && code <= '9'.to_int() {
    code - '0'.to_int() + 52
  } else if c == '.' {
    62
  } else {
    63
  }
}

///|
pub fn char6_decode(v : Int32) -> Char {
  let x = v & 0x3F
  if x < 26 {
    ('a'.to_int() + x).unsafe_to_char()
  } else if x < 52 {
    ('A'.to_int() + (x - 26)).unsafe_to_char()
  } else if x < 62 {
    ('0'.to_int() + (x - 52)).unsafe_to_char()
  } else if x == 62 {
    '.'
  } else {
    '_'
  }
}

///|
/// Bit-level writer producing little-endian LLVM Bitstreams.
pub struct BitWriter {
  bytes : Array[Byte]
  mut cur_word : UInt64
  mut cur_bits : Int32
  mut total_bits : Int32
}

///|
pub fn BitWriter::new() -> BitWriter {
  { bytes: [], cur_word: 0UL, cur_bits: 0, total_bits: 0, }
}

///|
pub fn BitWriter::write_bits(
  self : BitWriter,
  val : UInt64,
  num_bits : Int32,
) -> Unit {
  if num_bits <= 0 {
    return
  }
  let mask = if num_bits >= 64 {
    0xFFFFFFFFFFFFFFFFUL
  } else {
    (1UL << num_bits) - 1UL
  }
  let masked = val & mask
  self.cur_word = self.cur_word | (masked << self.cur_bits)
  self.cur_bits = self.cur_bits + num_bits
  self.total_bits = self.total_bits + num_bits
  while self.cur_bits >= 8 {
    self.bytes.push((self.cur_word & 0xFFUL).to_byte())
    self.cur_word = self.cur_word >> 8
    self.cur_bits = self.cur_bits - 8
  }
}

///|
pub fn BitWriter::write_vbr(
  self : BitWriter,
  val : UInt64,
  width : Int32,
) -> Unit {
  let w = if width < 2 { 2 } else { width }
  let threshold = 1UL << (w - 1)
  let mut v = val
  while true {
    if v < threshold {
      self.write_bits(v, w)
      return
    }
    self.write_bits((v & (threshold - 1UL)) | threshold, w)
    v = v >> (w - 1)
  }
}

///|
pub fn BitWriter::align_32(self : BitWriter) -> Unit {
  let rem = self.total_bits % 32
  if rem != 0 {
    self.write_bits(0UL, 32 - rem)
  }
}

///|
pub fn BitWriter::emit_magic(self : BitWriter) -> Unit {
  for b in bc_magic {
    self.write_bits(b.to_int().to_uint64(), 8)
  }
}

///|
pub fn BitWriter::enter_subblock(
  self : BitWriter,
  block_id : Int32,
  abbrev_len : Int32,
  parent_abbrev_len~ : Int32 = 2,
) -> Int32 {
  self.write_bits(abbrev_enter_subblock.to_uint64(), parent_abbrev_len)
  self.write_vbr(block_id.to_uint64(), 8)
  self.write_vbr(abbrev_len.to_uint64(), 4)
  self.align_32()
  let patch_idx = self.bytes.length()
  self.write_bits(0UL, 32)
  patch_idx
}

///|
pub fn BitWriter::end_block(
  self : BitWriter,
  patch_idx : Int32,
  abbrev_len : Int32,
) -> Unit {
  self.write_bits(abbrev_end_block.to_uint64(), abbrev_len)
  self.align_32()
  let words = ((self.bytes.length() - (patch_idx + 4)) / 4).to_uint64()
  self.bytes[patch_idx] = (words & 0xFFUL).to_byte()
  self.bytes[patch_idx + 1] = ((words >> 8) & 0xFFUL).to_byte()
  self.bytes[patch_idx + 2] = ((words >> 16) & 0xFFUL).to_byte()
  self.bytes[patch_idx + 3] = ((words >> 24) & 0xFFUL).to_byte()
}

///|
pub fn BitWriter::emit_unabbrev(
  self : BitWriter,
  code : Int32,
  ops : Array[UInt64],
  abbrev_len~ : Int32 = 2,
) -> Unit {
  self.write_bits(abbrev_unabbrev_record.to_uint64(), abbrev_len)
  self.write_vbr(code.to_uint64(), 6)
  self.write_vbr(ops.length().to_uint64(), 6)
  for op in ops {
    self.write_vbr(op, 6)
  }
}

///|
pub fn BitWriter::emit_str_record(
  self : BitWriter,
  code : Int32,
  s : String,
  abbrev_len~ : Int32 = 2,
) -> Unit {
  let ops : Array[UInt64] = []
  for i in 0..<s.length() {
    ops.push(s.get_char(i).unwrap().to_int().to_uint64())
  }
  self.emit_unabbrev(code, ops, abbrev_len~)
}

///|
pub fn BitWriter::to_bytes(self : BitWriter) -> Bytes {
  let out = self.bytes.copy()
  if self.cur_bits > 0 {
    out.push((self.cur_word & 0xFFUL).to_byte())
  }
  Bytes::from_array(out)
}
