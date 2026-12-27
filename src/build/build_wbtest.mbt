// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "builder and constant folding" {
  let ctx = Context::new()
  let m = ctx.create_module("demo")
  let f = @ir.Func::new("add", @ir.i32_ty(), [
    @ir.Param::new(@ir.i32_ty(), name="a"),
    @ir.Param::new(@ir.i32_ty(), name="b"),
  ])
  m.add_func(f)
  let entry = f.add_block("entry")
  let b = IrBuilder::new()
  b.position_at_end(f, entry)
  let folded = b.build_add(ctx.i32_const(20), ctx.i32_const(22))
  assert_true(folded.operand().ty().equal(@ir.i32_ty()))
  let sum = b.build_add(
    int_val(@ir.Param(0, "a", @ir.i32_ty())),
    int_val(@ir.Param(1, "b", @ir.i32_ty())),
    nsw=true,
  )
  b.build_ret(Some(sum.operand()))
  assert_eq(entry.insts.length(), 2)
}

///|
test "datalayout abi sizes and struct offsets" {
  let x64 = DataLayout::x86_64_linux()
  let w32 = DataLayout::wasm32_unknown()
  assert_eq(x64.alloc_size(@ir.ptr_ty()), 8L)
  assert_eq(w32.alloc_size(@ir.ptr_ty()), 4L)
  let fields = [@ir.i8_ty(), @ir.i32_ty(), @ir.i8_ty(), @ir.i64_ty()]
  let offsets = x64.struct_offsets(fields, false)
  assert_eq(offsets, [0L, 4L, 8L, 16L])
  let packed = x64.struct_offsets(fields, true)
  assert_eq(packed, [0L, 1L, 5L, 6L])
}
