// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// C++20/LLVM atomic memory ordering lattice.
pub(all) enum AtomicOrder {
  NotAtomic
  Unordered
  Monotonic
  Acquire
  Release
  AcqRel
  SeqCst
}

///|
pub fn AtomicOrder::rank(self : AtomicOrder) -> Int32 {
  match self {
    NotAtomic => 0
    Unordered => 1
    Monotonic => 2
    Acquire => 3
    Release => 4
    AcqRel => 5
    SeqCst => 6
  }
}

///|
pub fn AtomicOrder::to_ll(self : AtomicOrder) -> String {
  match self {
    NotAtomic => ""
    Unordered => "unordered"
    Monotonic => "monotonic"
    Acquire => "acquire"
    Release => "release"
    AcqRel => "acq_rel"
    SeqCst => "seq_cst"
  }
}

///|
pub(all) enum AtomicRmwOp {
  Xchg
  Add
  Sub
  And
  Nand
  Or
  Xor
  Max
  Min
  UMax
  UMin
  FAdd
  FSub
  FMax
  FMin
}

///|
pub fn AtomicRmwOp::to_ll(self : AtomicRmwOp) -> String {
  match self {
    Xchg => "xchg"
    Add => "add"
    Sub => "sub"
    And => "and"
    Nand => "nand"
    Or => "or"
    Xor => "xor"
    Max => "max"
    Min => "min"
    UMax => "umax"
    UMin => "umin"
    FAdd => "fadd"
    FSub => "fsub"
    FMax => "fmax"
    FMin => "fmin"
  }
}

///|
pub(all) enum SyncScope {
  System
  SingleThread
  Named(String)
}

///|
pub fn SyncScope::to_ll(self : SyncScope) -> String {
  match self {
    System => ""
    SingleThread => "syncscope(\"singlethread\")"
    Named(s) => "syncscope(\"\{s}\")"
  }
}

///|
pub(all) struct FastMath {
  nnan : Bool
  ninf : Bool
  nsz : Bool
  arcp : Bool
  contract : Bool
  afn : Bool
  reassoc : Bool
}

///|
pub fn FastMath::none() -> FastMath {
  {
    nnan: false,
    ninf: false,
    nsz: false,
    arcp: false,
    contract: false,
    afn: false,
    reassoc: false,
  }
}

///|
pub fn FastMath::fast() -> FastMath {
  {
    nnan: true,
    ninf: true,
    nsz: true,
    arcp: true,
    contract: true,
    afn: true,
    reassoc: true,
  }
}

///|
pub fn FastMath::is_fast(self : FastMath) -> Bool {
  self.nnan &&
  self.ninf &&
  self.nsz &&
  self.arcp &&
  self.contract &&
  self.afn &&
  self.reassoc
}

///|
pub fn FastMath::to_ll(self : FastMath) -> String {
  if self.is_fast() {
    return "fast"
  }
  let parts : Array[String] = []
  if self.nnan {
    parts.push("nnan")
  }
  if self.ninf {
    parts.push("ninf")
  }
  if self.nsz {
    parts.push("nsz")
  }
  if self.arcp {
    parts.push("arcp")
  }
  if self.contract {
    parts.push("contract")
  }
  if self.afn {
    parts.push("afn")
  }
  if self.reassoc {
    parts.push("reassoc")
  }
  parts.join(" ")
}

///|
pub(all) struct IntFlags {
  nsw : Bool
  nuw : Bool
  exact : Bool
}

///|
pub fn IntFlags::none() -> IntFlags {
  { nsw: false, nuw: false, exact: false, }
}

///|
pub fn IntFlags::to_ll(self : IntFlags) -> String {
  let parts : Array[String] = []
  if self.nuw {
    parts.push("nuw")
  }
  if self.nsw {
    parts.push("nsw")
  }
  if self.exact {
    parts.push("exact")
  }
  parts.join(" ")
}

///|
pub(all) enum BinOp {
  Add
  Sub
  Mul
  UDiv
  SDiv
  URem
  SRem
  Shl
  LShr
  AShr
  And
  Or
  Xor
  FAdd
  FSub
  FMul
  FDiv
  FRem
}

///|
pub fn BinOp::to_ll(self : BinOp) -> String {
  match self {
    Add => "add"
    Sub => "sub"
    Mul => "mul"
    UDiv => "udiv"
    SDiv => "sdiv"
    URem => "urem"
    SRem => "srem"
    Shl => "shl"
    LShr => "lshr"
    AShr => "ashr"
    And => "and"
    Or => "or"
    Xor => "xor"
    FAdd => "fadd"
    FSub => "fsub"
    FMul => "fmul"
    FDiv => "fdiv"
    FRem => "frem"
  }
}
