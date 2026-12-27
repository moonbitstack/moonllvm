// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) struct AlignSpec {
  abi : Int32
  pref : Int32
}

///|
/// Pure MoonBit LLVM `DataLayout` parser and ABI size/align/offset engine.
pub(all) struct DataLayout {
  little_endian : Bool
  raw : String
  ptr_bits : Map[Int32, Int32]
  ptr_align : Map[Int32, AlignSpec]
  int_align : Map[Int32, AlignSpec]
  fp_align : Map[Int32, AlignSpec]
  vec_align : Map[Int32, AlignSpec]
  agg_align : AlignSpec
  stack_align : Int32
}

///|
pub fn align_up(offset : Int64, align : Int64) -> Int64 {
  if align <= 1L {
    offset
  } else {
    let rem = offset % align
    if rem == 0L {
      offset
    } else {
      offset + (align - rem)
    }
  }
}

///|
fn parse_int_prefix(s : String) -> (Int32, String) {
  let mut i = 0
  let mut v = 0
  let mut has = false
  while i < s.length() {
    let c = s.get_char(i).unwrap()
    if c >= '0' && c <= '9' {
      has = true
      v = v * 10 + (c.to_int() - '0'.to_int())
      i = i + 1
    } else {
      break
    }
  }
  let rest = if i < s.length() {
    s.clamped_view(start=i).to_owned()
  } else {
    ""
  }
  (if has { v } else { 0 }, rest)
}

///|
fn parse_nums(s : String) -> Array[Int32] {
  let out : Array[Int32] = []
  for part in s.split(":") {
    let (v, _) = parse_int_prefix(part.to_owned())
    out.push(v)
  }
  out
}

///|
/// Parse an official LLVM datalayout string (e.g. `e-m:e-p:64:64-i64:64-f80:128-S128`).
pub fn DataLayout::parse(spec : String) -> DataLayout {
  let dl : DataLayout = {
    little_endian: true,
    raw: spec,
    ptr_bits: Map([]),
    ptr_align: Map([]),
    int_align: Map([]),
    fp_align: Map([]),
    vec_align: Map([]),
    agg_align: { abi: 0, pref: 64, },
    stack_align: 0,
  }
  dl.ptr_bits[0] = 64
  dl.ptr_align[0] = { abi: 64, pref: 64, }
  dl.int_align[1] = { abi: 8, pref: 8, }
  dl.int_align[8] = { abi: 8, pref: 8, }
  dl.int_align[16] = { abi: 16, pref: 16, }
  dl.int_align[32] = { abi: 32, pref: 32, }
  dl.int_align[64] = { abi: 32, pref: 64, }
  dl.fp_align[16] = { abi: 16, pref: 16, }
  dl.fp_align[32] = { abi: 32, pref: 32, }
  dl.fp_align[64] = { abi: 64, pref: 64, }
  dl.fp_align[128] = { abi: 128, pref: 128, }
  let mut little = true
  let mut agg : AlignSpec = { abi: 0, pref: 64, }
  let mut stack = 0
  for tok_view in spec.split("-") {
    let tok = tok_view.to_owned()
    if tok.is_empty() {
      continue
    }
    let ch = tok.get_char(0).unwrap()
    let body = tok.clamped_view(start=1).to_owned()
    if ch == 'e' {
      little = true
    } else if ch == 'E' {
      little = false
    } else if ch == 'p' {
      let colon = body.find(":")
      match colon {
        Some(idx) => {
          let (asp, _) = parse_int_prefix(body.clamped_view(end=idx).to_owned())
          let nums = parse_nums(body.clamped_view(start=idx + 1).to_owned())
          if nums.length() >= 2 {
            let bits = nums[0]
            let abi = nums[1]
            let pref = if nums.length() >= 3 { nums[2] } else { abi }
            dl.ptr_bits[asp] = bits
            dl.ptr_align[asp] = { abi, pref, }
          }
        }
        None => ()
      }
    } else if ch == 'i' || ch == 'f' || ch == 'v' {
      let (bits, rest) = parse_int_prefix(body)
      let after = if rest.has_prefix(":") {
        rest.clamped_view(start=1).to_owned()
      } else {
        rest
      }
      let nums = parse_nums(after)
      if nums.length() >= 1 {
        let abi = nums[0]
        let pref = if nums.length() >= 2 { nums[1] } else { abi }
        let entry : AlignSpec = { abi, pref, }
        if ch == 'i' {
          dl.int_align[bits] = entry
        } else if ch == 'f' {
          dl.fp_align[bits] = entry
        } else {
          dl.vec_align[bits] = entry
        }
      }
    } else if ch == 'a' {
      let after = if body.has_prefix(":") {
        body.clamped_view(start=1).to_owned()
      } else {
        body
      }
      let nums = parse_nums(after)
      if nums.length() >= 1 {
        let abi = nums[0]
        let pref = if nums.length() >= 2 { nums[1] } else { abi }
        agg = { abi, pref, }
      }
    } else if ch == 'S' {
      let (s, _) = parse_int_prefix(body)
      stack = s
    }
  }
  { ..dl, little_endian: little, agg_align: agg, stack_align: stack, }
}

///|
pub fn DataLayout::x86_64_linux() -> DataLayout {
  DataLayout::parse(
    "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128",
  )
}

///|
pub fn DataLayout::aarch64_darwin() -> DataLayout {
  DataLayout::parse("e-m:o-i64:64-i128:128-n32:64-S128-Fn32")
}

///|
pub fn DataLayout::riscv64_linux() -> DataLayout {
  DataLayout::parse("e-m:e-p:64:64-i64:64-i128:128-n32:64-S128")
}

///|
pub fn DataLayout::wasm32_unknown() -> DataLayout {
  DataLayout::parse("e-m:e-p:32:32-p10:8:8-p20:8:8-i64:64-f128:64-n32:64-S128")
}

///|
pub fn DataLayout::bit_size(
  self : DataLayout,
  ty : @ir.LlvmType,
  types~ : @ir.TypeTable = @ir.TypeTable::new(),
) -> Int64 {
  match ty {
    @ir.Void | @ir.Label | @ir.Token | @ir.Metadata | @ir.Func(_, _, _) => 0L
    @ir.Int(n) => n.to_int64()
    @ir.Half | @ir.BFloat => 16L
    @ir.Float => 32L
    @ir.Double => 64L
    @ir.X86Fp80 => 80L
    @ir.Fp128 => 128L
    @ir.Ptr(asp) => self.ptr_bits.get(asp).unwrap_or(64).to_int64()
    @ir.Vector(n, e) => n.to_int64() * self.bit_size(e, types~)
    @ir.ScalableVector(n, e) => n.to_int64() * self.bit_size(e, types~)
    @ir.Array(n, e) => n * self.alloc_size(e, types~) * 8L
    @ir.Struct(fields, packed) =>
      self.struct_total_bytes(fields, packed, types) * 8L
    @ir.NamedStruct(name) =>
      match types.resolve(name) {
        Some(def) => self.struct_total_bytes(def.fields, def.packed, types) * 8L
        None => 0L
      }
    @ir.TargetExt(_) => 0L
  }
}

///|
pub fn DataLayout::store_size(
  self : DataLayout,
  ty : @ir.LlvmType,
  types~ : @ir.TypeTable = @ir.TypeTable::new(),
) -> Int64 {
  (self.bit_size(ty, types~) + 7L) / 8L
}

///|
pub fn DataLayout::abi_align(
  self : DataLayout,
  ty : @ir.LlvmType,
  types~ : @ir.TypeTable = @ir.TypeTable::new(),
) -> Int64 {
  let bits : Int32 = match ty {
    @ir.Int(n) =>
      match self.int_align.get(n) {
        Some(sp) => sp.abi
        None =>
          if n <= 8 {
            8
          } else if n <= 16 {
            16
          } else if n <= 32 {
            32
          } else {
            64
          }
      }
    @ir.Half | @ir.BFloat =>
      self.fp_align.get(16).map(fn(s) { s.abi }).unwrap_or(16)
    @ir.Float => self.fp_align.get(32).map(fn(s) { s.abi }).unwrap_or(32)
    @ir.Double => self.fp_align.get(64).map(fn(s) { s.abi }).unwrap_or(64)
    @ir.X86Fp80 => self.fp_align.get(80).map(fn(s) { s.abi }).unwrap_or(128)
    @ir.Fp128 => self.fp_align.get(128).map(fn(s) { s.abi }).unwrap_or(128)
    @ir.Ptr(asp) => self.ptr_align.get(asp).map(fn(s) { s.abi }).unwrap_or(64)
    @ir.Vector(n, e) => {
      let total = n * self.bit_size(e, types~).to_int()
      self.vec_align.get(total).map(fn(s) { s.abi }).unwrap_or(total)
    }
    @ir.ScalableVector(_, e) => self.abi_align(e, types~).to_int() * 8
    @ir.Array(_, e) => self.abi_align(e, types~).to_int() * 8
    @ir.Struct(fields, packed) =>
      if packed {
        8
      } else {
        let mut m = if self.agg_align.abi > 0 { self.agg_align.abi } else { 8 }
        for f in fields {
          let fa = self.abi_align(f, types~).to_int() * 8
          if fa > m {
            m = fa
          }
        }
        m
      }
    @ir.NamedStruct(name) =>
      match types.resolve(name) {
        Some(def) =>
          self.abi_align(@ir.Struct(def.fields, def.packed), types~).to_int() *
          8
        None => 8
      }
    _ => 8
  }
  let bytes = (bits + 7) / 8
  if bytes < 1 {
    1L
  } else {
    bytes.to_int64()
  }
}

///|
pub fn DataLayout::alloc_size(
  self : DataLayout,
  ty : @ir.LlvmType,
  types~ : @ir.TypeTable = @ir.TypeTable::new(),
) -> Int64 {
  align_up(self.store_size(ty, types~), self.abi_align(ty, types~))
}
