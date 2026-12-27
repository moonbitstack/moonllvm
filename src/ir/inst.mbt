// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) struct ValueId {
  id : Int32
}

///|
pub fn ValueId::new(id : Int32) -> ValueId {
  { id, }
}

///|
pub impl Eq for ValueId with fn equal(self, other) {
  self.id == other.id
}

///|
pub impl Show for ValueId with fn output(self, logger) {
  logger.write_string("%\{self.id}")
}

///|
pub(all) enum Operand {
  Local(ValueId, LlvmType)
  Param(Int32, String, LlvmType)
  Global(String, LlvmType)
  Const(Const)
  Asm(InlineAsm, LlvmType)
}

///|
pub fn Operand::ty(self : Operand) -> LlvmType {
  match self {
    Local(_, t) => t
    Param(_, _, t) => t
    Global(_, t) => t
    Const(c) => c.ty()
    Asm(_, t) => t
  }
}

///|
pub(all) struct PhiEdge {
  val : Operand
  block : String
}

///|
pub(all) struct SwitchCase {
  val : Const
  target : String
}

///|
pub(all) struct DbgInfo {
  var_meta : Int32
  expr_meta : Int32
  loc_meta : Int32
}

///|
/// Complete LLVM 21 instruction set algebra (65+ opcodes).
pub(all) enum InstKind {
  // Terminators
  Ret(Operand?)
  Br(String)
  CondBr(Operand, String, String)
  Switch(Operand, String, Array[SwitchCase])
  Invoke(LlvmType, Operand, Array[Operand], String, String, CallConv)
  Resume(Operand)
  CallBr(LlvmType, Operand, Array[Operand], String, Array[String])
  CatchSwitch(Operand?, Array[String], String?)
  CatchRet(Operand, String)
  CleanupRet(Operand, String?)
  Unreachable
  // Binary / Float / Unary
  Bin(BinOp, IntFlags, FastMath, Operand, Operand)
  FNeg(FastMath, Operand)
  // Memory & Atomics
  Alloca(LlvmType, Operand?, Int32, Bool)
  Load(LlvmType, Operand, Int32, Bool, AtomicOrder, SyncScope)
  Store(Operand, Operand, Int32, Bool, AtomicOrder, SyncScope)
  Fence(AtomicOrder, SyncScope)
  CmpXchg(Operand, Operand, Operand, Bool, AtomicOrder, AtomicOrder, SyncScope)
  AtomicRmw(AtomicRmwOp, Operand, Operand, AtomicOrder, SyncScope, Bool)
  Gep(LlvmType, Operand, Array[Operand], Bool)
  // Casts
  Cast(CastOp, Operand, LlvmType)
  // Aggregate & Vector
  ExtractValue(Operand, Array[Int32])
  InsertValue(Operand, Operand, Array[Int32])
  ExtractElement(Operand, Operand)
  InsertElement(Operand, Operand, Operand)
  ShuffleVector(Operand, Operand, Const)
  // Compare, Phi, Select, Freeze
  ICmp(ICmpPred, Operand, Operand)
  FCmp(FCmpPred, FastMath, Operand, Operand)
  Phi(LlvmType, Array[PhiEdge])
  Select(FastMath, Operand, Operand, Operand)
  Freeze(Operand)
  // Calls & EH
  Call(LlvmType, Operand, Array[Operand], CallConv, Bool, Array[OperandBundle])
  LandingPad(LlvmType, Bool, Array[Operand])
  VAArg(Operand, LlvmType)
  // LLVM 19+ non-instruction debug records
  DbgValue(Operand, DbgInfo)
  DbgDeclare(Operand, DbgInfo)
}

///|
pub fn InstKind::is_terminator(self : InstKind) -> Bool {
  match self {
    Ret(_)
    | Br(_)
    | CondBr(_, _, _)
    | Switch(_, _, _)
    | Invoke(_, _, _, _, _, _)
    | Resume(_)
    | CallBr(_, _, _, _, _)
    | CatchSwitch(_, _, _)
    | CatchRet(_, _)
    | CleanupRet(_, _)
    | Unreachable => true
    _ => false
  }
}

///|
pub fn InstKind::is_phi(self : InstKind) -> Bool {
  match self {
    Phi(_, _) => true
    _ => false
  }
}

///|
pub fn InstKind::is_dbg_record(self : InstKind) -> Bool {
  match self {
    DbgValue(_, _) | DbgDeclare(_, _) => true
    _ => false
  }
}

///|
pub fn InstKind::successors(self : InstKind) -> Array[String] {
  match self {
    Br(t) => [t]
    CondBr(_, t, f) => [t, f]
    Switch(_, def, cases) => {
      let out = [def]
      for c in cases {
        out.push(c.target)
      }
      out
    }
    Invoke(_, _, _, norm, unwind, _) => [norm, unwind]
    CallBr(_, _, _, def, ind) => {
      let out = [def]
      for t in ind {
        out.push(t)
      }
      out
    }
    CatchSwitch(_, handlers, unwind) => {
      let out : Array[String] = []
      for h in handlers {
        out.push(h)
      }
      match unwind {
        Some(u) => out.push(u)
        None => ()
      }
      out
    }
    CatchRet(_, dest) => [dest]
    CleanupRet(_, Some(dest)) => [dest]
    _ => []
  }
}

///|
pub(all) struct Inst {
  result : ValueId?
  name : String
  ty : LlvmType
  kind : InstKind
  dbg_loc : Int32?
}

///|
pub fn Inst::new(
  kind : InstKind,
  ty~ : LlvmType = Void,
  result~ : ValueId? = None,
  name~ : String = "",
  dbg_loc~ : Int32? = None,
) -> Inst {
  { result, name, ty, kind, dbg_loc, }
}

///|
pub(all) struct Block {
  label : String
  insts : Array[Inst]
}

///|
pub fn Block::new(label : String) -> Block {
  { label, insts: [], }
}

///|
pub fn Block::push(self : Block, inst : Inst) -> Unit {
  self.insts.push(inst)
}

///|
pub fn Block::terminator(self : Block) -> Inst? {
  if self.insts.is_empty() {
    None
  } else {
    let last = self.insts[self.insts.length() - 1]
    if last.kind.is_terminator() {
      Some(last)
    } else {
      None
    }
  }
}

///|
pub fn Block::iter(self : Block) -> Iter[Inst] {
  self.insts.iter()
}
