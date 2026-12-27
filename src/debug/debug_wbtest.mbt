// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "dibuilder emits dwarf5 and #dbg_value" {
  let m = @ir.Module::new("dbg")
  let f = @ir.Func::new("id", @ir.i32_ty(), [
    @ir.Param::new(@ir.i32_ty(), name="x"),
  ])
  let blk = f.add_block("entry")
  m.add_func(f)
  let dib = DiBuilder::new(m)
  let file = dib.create_file("main.mbt", "/src")
  let cu = dib.create_compile_unit(file)
  let sp = dib.create_subprogram("id", file, 1, cu)
  let ty = dib.create_basic_type("i32", 32L)
  let v = dib.create_local_var("x", sp.id, file, 1, ty, arg_index=1)
  let expr = dib.create_expression()
  let loc = dib.create_location(2, 3, sp.id)
  dib.emit_dbg_value(blk, @ir.Param(0, "x", @ir.i32_ty()), v, expr, loc)
  blk.push(@ir.Inst::new(@ir.Ret(Some(@ir.Param(0, "x", @ir.i32_ty())))))
  dib.finalize()
  assert_eq(m.named_meta.length(), 2)
  assert_true(blk.insts[0].kind.is_dbg_record())
}
