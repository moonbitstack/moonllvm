// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "link_modules merges globals and functions" {
  let a = @ir.Module::new("a")
  a.add_func(@ir.Func::new("f1", @ir.Void, []))
  let b = @ir.Module::new("b")
  b.add_func(@ir.Func::new("f1", @ir.Void, []))
  b.add_func(@ir.Func::new("f2", @ir.i32_ty(), []))
  link_modules(a, b)
  assert_eq(a.funcs.length(), 2)
}

///|
test "object format magic detection" {
  assert_eq(detect_object_format(b"\x7FELF"), "elf")
  assert_eq(detect_object_format(b"\x00asm"), "wasm")
  assert_eq(detect_object_format(b"\xCF\xFA\xED\xFE"), "macho64")
  assert_eq(detect_object_format(b"MZ\x90\x00"), "pe-coff")
}

///|
test "live TargetMachine emits object and assembly and MC disassembles" {
  if !@capi.probe_llvm().available {
    return
  }
  let triple = host_triple()
  assert_true(!triple.is_empty())
  let ir_text =
    #|define i32 @mul2(i32 %x) {
    #|entry:
    #|  %r = shl i32 %x, 1
    #|  ret i32 %r
    #|}
  let tm = TargetMachine::new(triple, opt_level=2)
  let obj = tm.emit_ir_to_bytes(ir_text, ObjectFile)
  assert_true(obj.length() > 100)
  let fmt = detect_object_format(obj)
  assert_true(
    fmt == "elf" || fmt == "macho64" || fmt == "coff" || fmt == "pe-coff",
  )
  let asm_bytes = tm.emit_ir_to_bytes(ir_text, AssemblyFile)
  assert_true(asm_bytes.length() > 20)
  let dis = Disassembler::new("x86_64-unknown-linux-gnu")
  // x86_64: `lea eax, [rdi+rdi]; ret`
  let insts = dis.disasm(b"\x8D\x04\x3F\xC3")
  assert_true(insts.length() >= 2)
}
