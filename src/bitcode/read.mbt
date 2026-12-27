// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn ops_to_str(ops : Array[UInt64], start~ : Int32 = 0) -> String {
  let buf = StringBuilder()
  for i in start..<ops.length() {
    let ch = (ops[i] & 0x7FUL).to_int().unsafe_to_char()
    buf.write_char(ch)
  }
  buf.to_string()
}

///|
/// Parse raw or wrapped LLVM Bitcode `.bc` binary bytes into an `@ir.Module`.
pub fn parse_bc(
  data : Bytes,
  max_depth~ : Int32 = 64,
  max_records~ : Int32 = 1000000,
) -> @ir.Module raise BitError {
  if data.length() < 4 {
    raise Refused("bitcode too short")
  }
  let c = BitCursor::from_bytes(data)
  let b0 = c.read_bits(8)
  let b1 = c.read_bits(8)
  let b2 = c.read_bits(8)
  let b3 = c.read_bits(8)
  let magic = b0 | (b1 << 8) | (b2 << 16) | (b3 << 24)
  if magic == bc_wrapper_magic.to_uint64() {
    let _ver = c.read_bits(32)
    let off = c.read_bits(32)
    let _sz = c.read_bits(32)
    let _cpu = c.read_bits(32)
    c.pos = off.to_int() * 8 + 32
  } else if b0 != b'B'.to_int().to_uint64() ||
    b1 != b'C'.to_int().to_uint64() ||
    b2 != 0xC0UL ||
    b3 != 0xDEUL {
    raise Refused("invalid LLVM bitcode magic")
  }
  let m = @ir.Module::new("bitcode")
  let stack : Array[(Int32, Int32)] = []
  let func_names : Array[String] = []
  let mut records = 0
  let mut abbrev_len = 2
  let mut cur_block = -1
  while c.bit_pos() + abbrev_len <= c.max_bits {
    let abbrev_id = c.read_bits(abbrev_len).to_int()
    if abbrev_id == abbrev_end_block {
      c.align_32()
      if stack.is_empty() {
        break
      }
      let (prev_blk, prev_len) = stack.pop().unwrap()
      cur_block = prev_blk
      abbrev_len = prev_len
    } else if abbrev_id == abbrev_enter_subblock {
      if stack.length() >= max_depth {
        raise Exceeded("bitcode block nesting depth exceeded \{max_depth}")
      }
      let bid = c.read_vbr(8).to_int()
      let new_len = c.read_vbr(4).to_int()
      c.align_32()
      let _word_len = c.read_bits(32)
      stack.push((cur_block, abbrev_len))
      cur_block = bid
      abbrev_len = if new_len < 2 { 2 } else { new_len }
    } else if abbrev_id == abbrev_unabbrev_record {
      records = records + 1
      if records > max_records {
        raise Exceeded("bitcode record limit exceeded \{max_records}")
      }
      let code = c.read_vbr(6).to_int()
      let nops = c.read_vbr(6).to_int()
      let ops : Array[UInt64] = []
      for _ in 0..<nops {
        ops.push(c.read_vbr(6))
      }
      if cur_block == block_module {
        if code == mod_code_triple {
          m.target_triple = ops_to_str(ops)
        } else if code == mod_code_datalayout {
          m.datalayout = ops_to_str(ops)
        } else if code == mod_code_source_filename {
          m.source_filename = ops_to_str(ops)
        }
      } else if cur_block == block_value_symtab &&
        code == 1 &&
        ops.length() >= 1 {
        func_names.push(ops_to_str(ops, start=1))
      }
    } else if abbrev_id == abbrev_define_abbrev {
      let nops = c.read_vbr(5).to_int()
      for _ in 0..<nops {
        let is_lit = c.read_bits(1)
        if is_lit == 1UL {
          let _ = c.read_vbr(8)
        } else {
          let enc = c.read_bits(3).to_int()
          if enc == 1 || enc == 2 {
            let _ = c.read_vbr(5)
          }
        }
      }
    } else {
      break
    }
  }
  for name in func_names {
    m.add_func(@ir.Func::new(name, @ir.Void, []))
  }
  m
}
