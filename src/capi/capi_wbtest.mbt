// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "probe_llvm returns typed unavailable for nonexistent lib_path" {
  let info = probe_llvm(lib_path="/nonexistent/libLLVM-99.so")
  assert_false(info.available)
  let res = try {
    let _ = ContextRef::create(lib_path="/nonexistent/libLLVM-99.so")
    false
  } catch {
    LlvmUnavailable(_) => true
    _ => false
  }
  assert_true(res)
}

///|
test "pure to capi bridge roundtrip" {
  let m = @ir.Module::new("bridge")
  let f = @ir.Func::new("id", @ir.i32_ty(), [
    @ir.Param::new(@ir.i32_ty(), name="x"),
  ])
  let b = f.add_block("entry")
  b.push(@ir.Inst::new(@ir.Ret(Some(@ir.Param(0, "x", @ir.i32_ty())))))
  m.add_func(f)
  let ref_mod = materialize_to_capi(m)
  assert_true(ref_mod.bc_bytes.length() >= 4)
  let back = import_from_capi(ref_mod)
  assert_eq(back.funcs.length(), 1)
  if probe_llvm().available {
    verify_module_capi(ref_mod)
    let bc = write_bitcode_capi(ref_mod)
    assert_eq(bc[0], b'B')
    assert_eq(bc[1], b'C')
    let printed = print_ir_from_bitcode_capi(bc)
    assert_true(printed.contains("define i32 @id"))
  }
  ref_mod.close()
}
