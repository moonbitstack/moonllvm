// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Exact IEEE-754 bit-pattern preserving floating-point constant.
pub(all) struct FpVal {
  ty : LlvmType
  bits_lo : UInt64
  bits_hi : UInt64
}

///|
pub fn FpVal::from_f32(v : Float) -> FpVal {
  { ty: Float, bits_lo: v.reinterpret_as_uint().to_uint64(), bits_hi: 0UL, }
}

///|
pub fn FpVal::from_f64(v : Double) -> FpVal {
  { ty: Double, bits_lo: v.reinterpret_as_uint64(), bits_hi: 0UL, }
}

///|
pub fn FpVal::from_f16(v : @fp.F16) -> FpVal {
  { ty: Half, bits_lo: v.bits.to_uint64(), bits_hi: 0UL, }
}

///|
pub fn FpVal::from_bf16(v : @fp.Bf16) -> FpVal {
  { ty: BFloat, bits_lo: v.bits.to_uint64(), bits_hi: 0UL, }
}

///|
pub fn FpVal::from_fp128(lo : UInt64, hi : UInt64) -> FpVal {
  { ty: Fp128, bits_lo: lo, bits_hi: hi, }
}

///|
pub fn FpVal::from_bits(ty : LlvmType, bits : UInt64) -> FpVal {
  { ty, bits_lo: bits, bits_hi: 0UL, }
}

///|
fn hex_u64(v : UInt64, width : Int32) -> String {
  let digits = "0123456789ABCDEF"
  let arr : Array[Char] = Array::make(width, '0')
  let mut x = v
  for i = width - 1; i >= 0; i = i - 1 {
    let idx = (x & 0xFUL).to_int()
    arr[i] = digits.get_char(idx).unwrap()
    x = x >> 4
  }
  String::from_array(arr)
}

///|
/// Emit exact LLVM hexadecimal float literal preserving `-0.0`, subnormals, and NaN payloads.
pub fn FpVal::to_ll_hex(self : FpVal) -> String {
  match self.ty {
    Double => "0x" + hex_u64(self.bits_lo, 16)
    Float => {
      let d = Float::reinterpret_from_uint(self.bits_lo.to_uint()).to_double()
      "0x" + hex_u64(d.reinterpret_as_uint64(), 16)
    }
    Half => "0xH" + hex_u64(self.bits_lo & 0xFFFFUL, 4)
    BFloat => "0xR" + hex_u64(self.bits_lo & 0xFFFFUL, 4)
    Fp128 => "0xL" + hex_u64(self.bits_hi, 16) + hex_u64(self.bits_lo, 16)
    X86Fp80 =>
      "0xK" + hex_u64(self.bits_hi & 0xFFFFUL, 4) + hex_u64(self.bits_lo, 16)
    _ => "0x" + hex_u64(self.bits_lo, 16)
  }
}

///|
pub(all) enum Const {
  Int(LlvmType, Int64)
  BigInt(LlvmType, String)
  Fp(FpVal)
  Null(LlvmType)
  ZeroInit(LlvmType)
  Undef(LlvmType)
  Poison(LlvmType)
  Array(LlvmType, Array[Const])
  Struct(LlvmType, Array[Const], Bool)
  Vector(LlvmType, Array[Const])
  GlobalRef(LlvmType, String)
  ConstCast(CastOp, Const, LlvmType)
  ConstGep(LlvmType, Const, Array[Const], Bool)
}

///|
pub fn Const::ty(self : Const) -> LlvmType {
  match self {
    Int(t, _) => t
    BigInt(t, _) => t
    Fp(v) => v.ty
    Null(t) => t
    ZeroInit(t) => t
    Undef(t) => t
    Poison(t) => t
    Array(t, _) => t
    Struct(t, _, _) => t
    Vector(t, _) => t
    GlobalRef(t, _) => t
    ConstCast(_, _, t) => t
    ConstGep(t, _, _, _) => t
  }
}

///|
pub fn Const::i1(v : Bool) -> Const {
  Int(Int(1), if v { 1L } else { 0L })
}

///|
pub fn Const::i8(v : Int32) -> Const {
  Int(Int(8), v.to_int64() & 0xFFL)
}

///|
pub fn Const::i32(v : Int32) -> Const {
  Int(Int(32), v.to_int64())
}

///|
pub fn Const::i64(v : Int64) -> Const {
  Int(Int(64), v)
}

///|
pub fn Const::f32(v : Float) -> Const {
  Fp(FpVal::from_f32(v))
}

///|
pub fn Const::f64(v : Double) -> Const {
  Fp(FpVal::from_f64(v))
}

///|
pub fn Const::to_ll(self : Const) -> String {
  match self {
    Int(Int(1), v) => if v != 0L { "true" } else { "false" }
    Int(_, v) => v.to_string()
    BigInt(_, s) => s
    Fp(v) => v.to_ll_hex()
    Null(_) => "null"
    ZeroInit(_) => "zeroinitializer"
    Undef(_) => "undef"
    Poison(_) => "poison"
    Array(_, elems) => {
      let inner = elems
        .map(fn(e) { "\{e.ty().to_ll()} \{e.to_ll()}" })
        .join(", ")
      "[\{inner}]"
    }
    Struct(_, elems, packed) => {
      let inner = elems
        .map(fn(e) { "\{e.ty().to_ll()} \{e.to_ll()}" })
        .join(", ")
      if packed {
        "<{ \{inner} }>"
      } else {
        "{ \{inner} }"
      }
    }
    Vector(_, elems) => {
      let inner = elems
        .map(fn(e) { "\{e.ty().to_ll()} \{e.to_ll()}" })
        .join(", ")
      "<\{inner}>"
    }
    GlobalRef(_, name) => "@\{name}"
    ConstCast(op, val, dest) =>
      "\{op.to_ll()} (\{val.ty().to_ll()} \{val.to_ll()} to \{dest.to_ll()})"
    ConstGep(src_ty, base, idxs, inbounds) => {
      let ib = if inbounds { " inbounds" } else { "" }
      let parts = idxs
        .map(fn(i) { "\{i.ty().to_ll()} \{i.to_ll()}" })
        .join(", ")
      "getelementptr\{ib} (\{src_ty.to_ll()}, \{base.ty().to_ll()} \{base.to_ll()}, \{parts})"
    }
  }
}
