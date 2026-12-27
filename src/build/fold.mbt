// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Open trait for pluggable constant/value folding strategies.
pub(open) trait ValueFold {
  fn fold_int_bin(Self, @ir.BinOp, @ir.LlvmType, Int64, Int64, @ir.IntFlags) -> @ir.Const?
  fn fold_icmp(Self, @ir.ICmpPred, @ir.LlvmType, Int64, Int64) -> @ir.Const?
  fn fold_fbin(Self, @ir.BinOp, @ir.LlvmType, Double, Double) -> @ir.Const?
}

///|
/// Default pure MoonBit constant folder matching LLVM `ConstantFold` semantics.
pub(all) struct ConstFolder {}

///|
pub fn ConstFolder::new() -> ConstFolder {
  ConstFolder::{ }
}

///|
fn mask_int(ty : @ir.LlvmType, v : Int64) -> Int64 {
  match ty {
    @ir.Int(bits) =>
      if bits >= 64 {
        v
      } else {
        let m = (1L << bits) - 1L
        v & m
      }
    _ => v
  }
}

///|
pub impl ValueFold for ConstFolder with fn fold_int_bin(
  _self,
  op,
  ty,
  a,
  b,
  _flags,
) {
  let res : Int64? = match op {
    @ir.Add => Some(mask_int(ty, a + b))
    @ir.Sub => Some(mask_int(ty, a - b))
    @ir.Mul => Some(mask_int(ty, a * b))
    @ir.UDiv =>
      if b == 0L {
        None
      } else {
        Some(
          mask_int(
            ty,
            (a.reinterpret_as_uint64() / b.reinterpret_as_uint64()).reinterpret_as_int64(),
          ),
        )
      }
    @ir.SDiv => if b == 0L { None } else { Some(mask_int(ty, a / b)) }
    @ir.URem =>
      if b == 0L {
        None
      } else {
        Some(
          mask_int(
            ty,
            (a.reinterpret_as_uint64() % b.reinterpret_as_uint64()).reinterpret_as_int64(),
          ),
        )
      }
    @ir.SRem => if b == 0L { None } else { Some(mask_int(ty, a % b)) }
    @ir.And => Some(mask_int(ty, a & b))
    @ir.Or => Some(mask_int(ty, a | b))
    @ir.Xor => Some(mask_int(ty, a ^ b))
    @ir.Shl => Some(mask_int(ty, a << (b.to_int() & 63)))
    @ir.LShr =>
      Some(
        mask_int(
          ty,
          (a.reinterpret_as_uint64() >> (b.to_int() & 63)).reinterpret_as_int64(),
        ),
      )
    @ir.AShr => Some(mask_int(ty, a >> (b.to_int() & 63)))
    _ => None
  }
  match res {
    Some(v) => Some(@ir.Int(ty, v))
    None => None
  }
}

///|
pub impl ValueFold for ConstFolder with fn fold_icmp(_self, pred, _ty, a, b) {
  let ua = a.reinterpret_as_uint64()
  let ub = b.reinterpret_as_uint64()
  let cond = match pred {
    @ir.Eq => a == b
    @ir.Ne => a != b
    @ir.UGt => ua > ub
    @ir.UGe => ua >= ub
    @ir.ULt => ua < ub
    @ir.ULe => ua <= ub
    @ir.SGt => a > b
    @ir.SGe => a >= b
    @ir.SLt => a < b
    @ir.SLe => a <= b
  }
  Some(@ir.Const::i1(cond))
}

///|
pub impl ValueFold for ConstFolder with fn fold_fbin(_self, op, ty, a, b) {
  let r : Double? = match op {
    @ir.FAdd => Some(a + b)
    @ir.FSub => Some(a - b)
    @ir.FMul => Some(a * b)
    @ir.FDiv => Some(a / b)
    @ir.FRem => Some(a % b)
    _ => None
  }
  match r {
    Some(v) =>
      match ty {
        @ir.Float => Some(@ir.Const::f32(Float::from_double(v)))
        _ => Some(@ir.Const::f64(v))
      }
    None => None
  }
}
