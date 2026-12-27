// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Standard LLVM intrinsic catalog covering bitops, overflow arithmetic, math, memory, and vectors.
pub(all) enum Intrinsic {
  CtPop
  Ctlz
  Cttz
  Bswap
  BitReverse
  SAddWithOverflow
  UAddWithOverflow
  SMulWithOverflow
  UMulWithOverflow
  Fma
  Sqrt
  Pow
  Sin
  Cos
  Floor
  Ceil
  Memcpy
  Memmove
  Memset
  LifetimeStart
  LifetimeEnd
  Assume
  Expect
  VectorReduceAdd
  VectorReduceFAdd
  MaskedLoad
  MaskedStore
  Trap
  DebugTrap
  FrameAddress
  ReturnAddress
  Custom(String)
}

///|
fn ty_mangle(ty : LlvmType) -> String {
  match ty {
    Void => "void"
    Int(n) => "i\{n}"
    Half => "f16"
    BFloat => "bf16"
    Float => "f32"
    Double => "f64"
    Fp128 => "f128"
    X86Fp80 => "f80"
    Ptr(0) => "p0"
    Ptr(n) => "p\{n}"
    Vector(n, e) => "v\{n}\{ty_mangle(e)}"
    ScalableVector(n, e) => "nxv\{n}\{ty_mangle(e)}"
    _ => "agg"
  }
}

///|
/// Compute the canonical overloaded LLVM intrinsic symbol name.
pub fn intrinsic_name(intr : Intrinsic, types : Array[LlvmType]) -> String {
  let base = match intr {
    CtPop => "llvm.ctpop"
    Ctlz => "llvm.ctlz"
    Cttz => "llvm.cttz"
    Bswap => "llvm.bswap"
    BitReverse => "llvm.bitreverse"
    SAddWithOverflow => "llvm.sadd.with.overflow"
    UAddWithOverflow => "llvm.uadd.with.overflow"
    SMulWithOverflow => "llvm.smul.with.overflow"
    UMulWithOverflow => "llvm.umul.with.overflow"
    Fma => "llvm.fma"
    Sqrt => "llvm.sqrt"
    Pow => "llvm.pow"
    Sin => "llvm.sin"
    Cos => "llvm.cos"
    Floor => "llvm.floor"
    Ceil => "llvm.ceil"
    Memcpy => "llvm.memcpy"
    Memmove => "llvm.memmove"
    Memset => "llvm.memset"
    LifetimeStart => "llvm.lifetime.start"
    LifetimeEnd => "llvm.lifetime.end"
    Assume => "llvm.assume"
    Expect => "llvm.expect"
    VectorReduceAdd => "llvm.vector.reduce.add"
    VectorReduceFAdd => "llvm.vector.reduce.fadd"
    MaskedLoad => "llvm.masked.load"
    MaskedStore => "llvm.masked.store"
    Trap => "llvm.trap"
    DebugTrap => "llvm.debugtrap"
    FrameAddress => "llvm.frameaddress"
    ReturnAddress => "llvm.returnaddress"
    Custom(name) => name
  }
  if types.is_empty() {
    base
  } else {
    let suffix = types.map(ty_mangle).join(".")
    "\{base}.\{suffix}"
  }
}

///|
/// Return the function signature for common LLVM intrinsics.
pub fn intrinsic_sig(intr : Intrinsic, ty : LlvmType) -> LlvmType {
  match intr {
    CtPop | Bswap | BitReverse => Func(ty, [ty], false)
    Ctlz | Cttz => Func(ty, [ty, i1_ty()], false)
    SAddWithOverflow | UAddWithOverflow | SMulWithOverflow | UMulWithOverflow =>
      Func(Struct([ty, i1_ty()], false), [ty, ty], false)
    Sqrt | Sin | Cos | Floor | Ceil => Func(ty, [ty], false)
    Pow => Func(ty, [ty, ty], false)
    Fma => Func(ty, [ty, ty, ty], false)
    Assume => Func(Void, [i1_ty()], false)
    Expect => Func(ty, [ty, ty], false)
    Trap | DebugTrap => Func(Void, [], false)
    FrameAddress | ReturnAddress => Func(ptr_ty(), [i32_ty()], false)
    Memcpy | Memmove => Func(Void, [ptr_ty(), ptr_ty(), ty, i1_ty()], false)
    Memset => Func(Void, [ptr_ty(), i8_ty(), ty, i1_ty()], false)
    LifetimeStart | LifetimeEnd => Func(Void, [i64_ty(), ptr_ty()], false)
    VectorReduceAdd =>
      match ty {
        Vector(_, e) | ScalableVector(_, e) => Func(e, [ty], false)
        _ => Func(ty, [ty], false)
      }
    VectorReduceFAdd =>
      match ty {
        Vector(_, e) | ScalableVector(_, e) => Func(e, [e, ty], false)
        _ => Func(ty, [ty, ty], false)
      }
    _ => Func(ty, [], false)
  }
}
