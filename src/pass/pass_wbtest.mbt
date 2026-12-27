// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "canonicalize removes unreachable block" {
  let m = @ir.Module::new("opt")
  let f = @ir.Func::new("fn1", @ir.Void, [])
  let entry = f.add_block("entry")
  entry.push(@ir.Inst::new(@ir.Ret(None)))
  let dead = f.add_block("dead")
  dead.push(@ir.Inst::new(@ir.Unreachable))
  m.add_func(f)
  let changed = canonicalize_module(m)
  assert_eq(changed, 1)
  assert_eq(f.blocks.length(), 1)
  assert_eq(f.blocks[0].label, "entry")
}

///|
test "pipeline preset names match New PassManager" {
  assert_eq(OptLevel::O3.to_pipeline(), "default<O3>")
  assert_eq(PassPipeline::preset(Os).spec, "default<Os>")
  assert_true(PassPipeline::preset(O3).loop_vectorize)
}

///|
test "live LLVMRunPasses optimizes alloca to constant return" {
  if !@capi.probe_llvm().available {
    return
  }
  let ir_text =
    #|define i32 @const_fold() {
    #|entry:
    #|  %p = alloca i32
    #|  store i32 20, ptr %p
    #|  %v = load i32, ptr %p
    #|  %r = add i32 %v, 22
    #|  ret i32 %r
    #|}
  let out = run_passes_ir(ir_text, PassPipeline::preset(O3))
  assert_true(out.contains("ret i32 42"))
}
