// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) enum ICmpPred {
  Eq
  Ne
  UGt
  UGe
  ULt
  ULe
  SGt
  SGe
  SLt
  SLe
}

///|
pub fn ICmpPred::to_ll(self : ICmpPred) -> String {
  match self {
    Eq => "eq"
    Ne => "ne"
    UGt => "ugt"
    UGe => "uge"
    ULt => "ult"
    ULe => "ule"
    SGt => "sgt"
    SGe => "sge"
    SLt => "slt"
    SLe => "sle"
  }
}

///|
pub(all) enum FCmpPred {
  False
  OEq
  OGt
  OGe
  OLt
  OLe
  ONe
  Ord
  UEq
  UGt
  UGe
  ULt
  ULe
  UNe
  Uno
  True
}

///|
pub fn FCmpPred::to_ll(self : FCmpPred) -> String {
  match self {
    False => "false"
    OEq => "oeq"
    OGt => "ogt"
    OGe => "oge"
    OLt => "olt"
    OLe => "ole"
    ONe => "one"
    Ord => "ord"
    UEq => "ueq"
    UGt => "ugt"
    UGe => "uge"
    ULt => "ult"
    ULe => "ule"
    UNe => "une"
    Uno => "uno"
    True => "true"
  }
}

///|
pub(all) enum CastOp {
  Trunc
  ZExt
  SExt
  FpToUi
  FpToSi
  UiToFp
  SiToFp
  FpTrunc
  FpExt
  PtrToInt
  IntToPtr
  BitCast
  AddrSpaceCast
}

///|
pub fn CastOp::to_ll(self : CastOp) -> String {
  match self {
    Trunc => "trunc"
    ZExt => "zext"
    SExt => "sext"
    FpToUi => "fptoui"
    FpToSi => "fptosi"
    UiToFp => "uitofp"
    SiToFp => "sitofp"
    FpTrunc => "fptrunc"
    FpExt => "fpext"
    PtrToInt => "ptrtoint"
    IntToPtr => "inttoptr"
    BitCast => "bitcast"
    AddrSpaceCast => "addrspacecast"
  }
}
