// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "config merge and error classification" {
  let cfg = LlvmConfig::resolve(opt_level=3, lib_path="/usr/lib/libLLVM.so")
  assert_eq(cfg.opt_level, 3)
  assert_eq(cfg.lib_path, "/usr/lib/libLLVM.so")
  assert_eq(LlvmError::Refused("bad").error_class(), @moonward.Refused)
  assert_eq(LlvmError::Exceeded("big").error_class(), @moonward.Exceeded)
  assert_eq(LlvmError::LlvmUnavailable("no").error_class(), @moonward.Broken)
}

///|
test "end-to-end pure IR build, verify, print, bitcode" {
  let ctx = Context::new()
  let m = ctx.create_module("e2e", target_triple="x86_64-unknown-linux-gnu")
  let f = Func::new("add1", i32_ty(), [Param::new(i32_ty(), name="x")])
  m.add_func(f)
  let entry = f.add_block("entry")
  let b = IrBuilder::new()
  b.position_at_end(f, entry)
  let r = b.build_add(
    int_val(Param(0, "x", i32_ty())),
    ctx.i32_const(1),
    nsw=true,
  )
  b.build_ret(Some(r.operand()))
  assert_eq(verify_module(m).length(), 0)
  let ll = print_ll(m)
  assert_true(ll.contains("define i32 @add1(i32 %x)"))
  let bc = write_bc(m)
  let decoded = parse_bc(bc)
  assert_eq(decoded.funcs[0].name, "add1")
}
