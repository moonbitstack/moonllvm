// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn main {
  let ctx = @moonllvm.Context::new()
  let m = ctx.create_module("demo", target_triple="x86_64-unknown-linux-gnu")
  let f = @moonllvm.Func::new("add1", @moonllvm.i32_ty(), [
    @moonllvm.Param::new(@moonllvm.i32_ty(), name="x"),
  ])
  m.add_func(f)
  let entry = f.add_block("entry")
  let b = @moonllvm.IrBuilder::new()
  b.position_at_end(f, entry)
  let sum = b.build_add(
    @moonllvm.int_val(@moonllvm.Operand::Param(0, "x", @moonllvm.i32_ty())),
    ctx.i32_const(1),
    nsw=true,
  )
  b.build_ret(Some(sum.operand()))
  let diags = @moonllvm.verify_module(m)
  let ll = @moonllvm.print_ll(m)
  let bc = @moonllvm.write_bc(m)
  println(
    "diags=\{diags.length()} ll_bytes=\{ll.length()} bc_bytes=\{bc.length()}",
  )
  let info = @moonllvm.probe_llvm()
  println(
    "libLLVM available=\{info.available} version=\{info.version_major}.\{info.version_minor}",
  )
}
