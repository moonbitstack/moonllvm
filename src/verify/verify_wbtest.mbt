// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "valid function passes verifier" {
  let f = @ir.Func::new("ok", @ir.i32_ty(), [
    @ir.Param::new(@ir.i32_ty(), name="x"),
  ])
  let b = f.add_block("entry")
  let id = f.fresh_id()
  b.push(
    @ir.Inst::new(
      @ir.Bin(
        @ir.Add,
        @ir.IntFlags::none(),
        @ir.FastMath::none(),
        @ir.Param(0, "x", @ir.i32_ty()),
        @ir.Const(@ir.Const::i32(1)),
      ),
      ty=@ir.i32_ty(),
      result=Some(id),
    ),
  )
  b.push(@ir.Inst::new(@ir.Ret(Some(@ir.Local(id, @ir.i32_ty())))))
  assert_eq(verify_func(f).length(), 0)
}

///|
test "missing terminator and phi parity caught" {
  let f = @ir.Func::new("bad", @ir.i32_ty(), [])
  let entry = f.add_block("entry")
  entry.push(@ir.Inst::new(@ir.Br("merge")))
  let merge = f.add_block("merge")
  let p = f.fresh_id()
  merge.push(
    @ir.Inst::new(
      @ir.Phi(@ir.i32_ty(), [
        { val: @ir.Const(@ir.Const::i32(1)), block: "entry", },
        { val: @ir.Const(@ir.Const::i32(2)), block: "ghost", },
      ]),
      ty=@ir.i32_ty(),
      result=Some(p),
    ),
  )
  let diags = verify_func(f)
  assert_true(diags.length() >= 2)
}

///|
test "use before def caught" {
  let f = @ir.Func::new("order", @ir.i32_ty(), [])
  let b = f.add_block("entry")
  let future = @ir.ValueId::new(99)
  b.push(@ir.Inst::new(@ir.Ret(Some(@ir.Local(future, @ir.i32_ty())))))
  let diags = verify_func(f)
  assert_true(diags.length() >= 1)
}
