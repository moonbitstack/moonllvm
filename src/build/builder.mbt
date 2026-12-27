// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Type-safe IR builder with optional constant folding and phantom-typed value handles.
pub struct IrBuilder {
  mut func : @ir.Func?
  mut block : @ir.Block?
  folder : ConstFolder
  fold_enabled : Bool
}

///|
pub fn IrBuilder::new(fold_enabled~ : Bool = true) -> IrBuilder {
  { func: None, block: None, folder: ConstFolder::new(), fold_enabled, }
}

///|
pub fn IrBuilder::position_at_end(
  self : IrBuilder,
  func : @ir.Func,
  block : @ir.Block,
) -> Unit {
  self.func = Some(func)
  self.block = Some(block)
}

///|
fn IrBuilder::emit(
  self : IrBuilder,
  kind : @ir.InstKind,
  ty : @ir.LlvmType,
  name~ : String = "",
) -> @ir.Operand {
  let func = self.func.unwrap()
  let blk = self.block.unwrap()
  if ty.equal(@ir.Void) {
    blk.push(@ir.Inst::new(kind, ty~, name~))
    return @ir.Const(@ir.Undef(@ir.Void))
  }
  let id = func.fresh_id()
  blk.push(@ir.Inst::new(kind, ty~, result=Some(id), name~))
  @ir.Local(id, ty)
}

///|
pub fn IrBuilder::build_int_bin(
  self : IrBuilder,
  op : @ir.BinOp,
  lhs : Value[IntVal],
  rhs : Value[IntVal],
  flags~ : @ir.IntFlags = @ir.IntFlags::none(),
  name~ : String = "",
) -> Value[IntVal] {
  if self.fold_enabled {
    match (lhs.op, rhs.op) {
      (@ir.Const(@ir.Int(ty, a)), @ir.Const(@ir.Int(_, b))) =>
        match ValueFold::fold_int_bin(self.folder, op, ty, a, b, flags) {
          Some(c) => return int_val(@ir.Const(c))
          None => ()
        }
      _ => ()
    }
  }
  int_val(
    self.emit(
      @ir.Bin(op, flags, @ir.FastMath::none(), lhs.op, rhs.op),
      lhs.ty(),
      name~,
    ),
  )
}

///|
pub fn IrBuilder::build_add(
  self : IrBuilder,
  lhs : Value[IntVal],
  rhs : Value[IntVal],
  nsw~ : Bool = false,
  nuw~ : Bool = false,
  name~ : String = "",
) -> Value[IntVal] {
  self.build_int_bin(
    @ir.Add,
    lhs,
    rhs,
    flags={ nsw, nuw, exact: false, },
    name~,
  )
}

///|
pub fn IrBuilder::build_sub(
  self : IrBuilder,
  lhs : Value[IntVal],
  rhs : Value[IntVal],
  nsw~ : Bool = false,
  nuw~ : Bool = false,
  name~ : String = "",
) -> Value[IntVal] {
  self.build_int_bin(
    @ir.Sub,
    lhs,
    rhs,
    flags={ nsw, nuw, exact: false, },
    name~,
  )
}

///|
pub fn IrBuilder::build_mul(
  self : IrBuilder,
  lhs : Value[IntVal],
  rhs : Value[IntVal],
  nsw~ : Bool = false,
  nuw~ : Bool = false,
  name~ : String = "",
) -> Value[IntVal] {
  self.build_int_bin(
    @ir.Mul,
    lhs,
    rhs,
    flags={ nsw, nuw, exact: false, },
    name~,
  )
}

///|
pub fn IrBuilder::build_fbin(
  self : IrBuilder,
  op : @ir.BinOp,
  lhs : Value[FloatVal],
  rhs : Value[FloatVal],
  fmf~ : @ir.FastMath = @ir.FastMath::none(),
  name~ : String = "",
) -> Value[FloatVal] {
  float_val(
    self.emit(
      @ir.Bin(op, @ir.IntFlags::none(), fmf, lhs.op, rhs.op),
      lhs.ty(),
      name~,
    ),
  )
}

///|
pub fn IrBuilder::build_icmp(
  self : IrBuilder,
  pred : @ir.ICmpPred,
  lhs : Value[IntVal],
  rhs : Value[IntVal],
  name~ : String = "",
) -> Value[IntVal] {
  if self.fold_enabled {
    match (lhs.op, rhs.op) {
      (@ir.Const(@ir.Int(ty, a)), @ir.Const(@ir.Int(_, b))) =>
        match ValueFold::fold_icmp(self.folder, pred, ty, a, b) {
          Some(c) => return int_val(@ir.Const(c))
          None => ()
        }
      _ => ()
    }
  }
  int_val(self.emit(@ir.ICmp(pred, lhs.op, rhs.op), @ir.i1_ty(), name~))
}

///|
pub fn IrBuilder::build_alloca(
  self : IrBuilder,
  ty : @ir.LlvmType,
  align~ : Int32 = 0,
  name~ : String = "",
) -> Value[PtrVal] {
  ptr_val(self.emit(@ir.Alloca(ty, None, align, false), @ir.ptr_ty(), name~))
}

///|
pub fn IrBuilder::build_load(
  self : IrBuilder,
  ty : @ir.LlvmType,
  ptr : Value[PtrVal],
  align~ : Int32 = 0,
  volatile_~ : Bool = false,
  name~ : String = "",
) -> @ir.Operand {
  self.emit(
    @ir.Load(ty, ptr.op, align, volatile_, @ir.NotAtomic, @ir.System),
    ty,
    name~,
  )
}

///|
pub fn IrBuilder::build_store(
  self : IrBuilder,
  val : @ir.Operand,
  ptr : Value[PtrVal],
  align~ : Int32 = 0,
  volatile_~ : Bool = false,
) -> Unit {
  let _ = self.emit(
    @ir.Store(val, ptr.op, align, volatile_, @ir.NotAtomic, @ir.System),
    @ir.Void,
  )
}

///|
pub fn IrBuilder::build_gep(
  self : IrBuilder,
  src_ty : @ir.LlvmType,
  ptr : Value[PtrVal],
  indices : Array[@ir.Operand],
  inbounds~ : Bool = true,
  name~ : String = "",
) -> Value[PtrVal] {
  ptr_val(
    self.emit(@ir.Gep(src_ty, ptr.op, indices, inbounds), ptr.ty(), name~),
  )
}

///|
pub fn IrBuilder::build_cast(
  self : IrBuilder,
  op : @ir.CastOp,
  val : @ir.Operand,
  dest : @ir.LlvmType,
  name~ : String = "",
) -> @ir.Operand {
  self.emit(@ir.Cast(op, val, dest), dest, name~)
}

///|
pub fn IrBuilder::build_phi(
  self : IrBuilder,
  ty : @ir.LlvmType,
  edges : Array[@ir.PhiEdge],
  name~ : String = "",
) -> @ir.Operand {
  self.emit(@ir.Phi(ty, edges), ty, name~)
}

///|
pub fn IrBuilder::build_select(
  self : IrBuilder,
  cond : Value[IntVal],
  tval : @ir.Operand,
  fval : @ir.Operand,
  name~ : String = "",
) -> @ir.Operand {
  self.emit(
    @ir.Select(@ir.FastMath::none(), cond.op, tval, fval),
    tval.ty(),
    name~,
  )
}

///|
pub fn IrBuilder::build_freeze(
  self : IrBuilder,
  val : @ir.Operand,
  name~ : String = "",
) -> @ir.Operand {
  self.emit(@ir.Freeze(val), val.ty(), name~)
}

///|
pub fn IrBuilder::build_call(
  self : IrBuilder,
  ret_ty : @ir.LlvmType,
  callee : @ir.Operand,
  args : Array[@ir.Operand],
  cc~ : @ir.CallConv = @ir.C,
  tail~ : Bool = false,
  name~ : String = "",
) -> @ir.Operand {
  self.emit(@ir.Call(ret_ty, callee, args, cc, tail, []), ret_ty, name~)
}

///|
pub fn IrBuilder::build_ret(self : IrBuilder, val : @ir.Operand?) -> Unit {
  let _ = self.emit(@ir.Ret(val), @ir.Void)
}

///|
pub fn IrBuilder::build_br(self : IrBuilder, target : String) -> Unit {
  let _ = self.emit(@ir.Br(target), @ir.Void)
}

///|
pub fn IrBuilder::build_cond_br(
  self : IrBuilder,
  cond : Value[IntVal],
  tblock : String,
  fblock : String,
) -> Unit {
  let _ = self.emit(@ir.CondBr(cond.op, tblock, fblock), @ir.Void)
}

///|
pub fn IrBuilder::build_unreachable(self : IrBuilder) -> Unit {
  let _ = self.emit(@ir.Unreachable, @ir.Void)
}
