// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Phantom marker for integer SSA values.
pub(all) struct IntVal {}

///|
/// Phantom marker for floating-point SSA values.
pub(all) struct FloatVal {}

///|
/// Phantom marker for opaque pointer SSA values.
pub(all) struct PtrVal {}

///|
/// Phantom marker for vector SSA values.
pub(all) struct VecVal {}

///|
/// Phantom marker for aggregate (array/struct) SSA values.
pub(all) struct AggVal {}

///|
/// Phantom marker for callable function values.
pub(all) struct FnVal {}

///|
/// Phantom-typed value handle eliminating Rust-style `'ctx` lifetime contagion.
pub(all) struct Value[K] {
  op : @ir.Operand
  _marker : K
}

///|
pub fn[K] Value::operand(self : Value[K]) -> @ir.Operand {
  self.op
}

///|
pub fn[K] Value::ty(self : Value[K]) -> @ir.LlvmType {
  self.op.ty()
}

///|
pub fn int_val(op : @ir.Operand) -> Value[IntVal] {
  { op, _marker: IntVal::{ }, }
}

///|
pub fn float_val(op : @ir.Operand) -> Value[FloatVal] {
  { op, _marker: FloatVal::{ }, }
}

///|
pub fn ptr_val(op : @ir.Operand) -> Value[PtrVal] {
  { op, _marker: PtrVal::{ }, }
}

///|
pub fn vec_val(op : @ir.Operand) -> Value[VecVal] {
  { op, _marker: VecVal::{ }, }
}

///|
pub fn agg_val(op : @ir.Operand) -> Value[AggVal] {
  { op, _marker: AggVal::{ }, }
}

///|
pub fn fn_val(op : @ir.Operand) -> Value[FnVal] {
  { op, _marker: FnVal::{ }, }
}

///|
/// Arena-backed LLVM compilation context owning modules and interned types.
pub struct Context {
  types : @ir.TypeTable
  modules : @seq.Arena[@ir.Module]
}

///|
pub fn Context::new() -> Context {
  { types: @ir.TypeTable::new(), modules: @seq.Arena::new(), }
}

///|
pub fn Context::create_module(
  self : Context,
  name : String,
  datalayout~ : String = "",
  target_triple~ : String = "",
) -> @ir.Module {
  let m = @ir.Module::new(name, datalayout~, target_triple~)
  let _ = self.modules.alloc(m)
  m
}

///|
pub fn Context::i1_const(_self : Context, v : Bool) -> Value[IntVal] {
  int_val(@ir.Const(@ir.Const::i1(v)))
}

///|
pub fn Context::i8_const(_self : Context, v : Int32) -> Value[IntVal] {
  int_val(@ir.Const(@ir.Const::i8(v)))
}

///|
pub fn Context::i32_const(_self : Context, v : Int32) -> Value[IntVal] {
  int_val(@ir.Const(@ir.Const::i32(v)))
}

///|
pub fn Context::i64_const(_self : Context, v : Int64) -> Value[IntVal] {
  int_val(@ir.Const(@ir.Const::i64(v)))
}

///|
pub fn Context::f32_const(_self : Context, v : Float) -> Value[FloatVal] {
  float_val(@ir.Const(@ir.Const::f32(v)))
}

///|
pub fn Context::f64_const(_self : Context, v : Double) -> Value[FloatVal] {
  float_val(@ir.Const(@ir.Const::f64(v)))
}

///|
pub fn Context::null_ptr(
  _self : Context,
  addrspace~ : Int32 = 0,
) -> Value[PtrVal] {
  ptr_val(@ir.Const(@ir.Null(@ir.Ptr(addrspace))))
}
