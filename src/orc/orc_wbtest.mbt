// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "symbol table and object memory cache" {
  let tbl = SymbolTable::new()
  tbl.set("host_add", 0x1000UL)
  assert_eq(SymbolResolver::resolve_symbol(tbl, "host_add"), Some(0x1000UL))
  assert_eq(SymbolResolver::resolve_symbol(tbl, "missing"), None)
  let cache = MemCache::new()
  ObjectMemory::put_object(cache, "m1", b"\x7FELF")
  assert_eq(ObjectMemory::get_object(cache, "m1"), Some(b"\x7FELF"))
}

///|
test "create_lljit returns typed unavailable for nonexistent lib_path" {
  let res = try {
    let _ = create_lljit(lib_path="/nonexistent/libLLVM-99.so")
    false
  } catch {
    @capi.LlvmUnavailable(_) => true
    _ => false
  }
  assert_true(res)
}

///|
test "live ORC v2 LLJIT runs fib(10) and host symbol callback" {
  if !@capi.probe_llvm().available {
    return
  }
  let jit = create_lljit()
  jit.define_absolute("mlv_host_add", host_add_addr())
  let ir_text =
    #|declare i64 @mlv_host_add(i64, i64)
    #|
    #|define i64 @fib(i64 %n) {
    #|entry:
    #|  %c = icmp slt i64 %n, 2
    #|  br i1 %c, label %base, label %rec
    #|base:
    #|  ret i64 %n
    #|rec:
    #|  %n1 = sub i64 %n, 1
    #|  %n2 = sub i64 %n, 2
    #|  %a = call i64 @fib(i64 %n1)
    #|  %b = call i64 @fib(i64 %n2)
    #|  %s = call i64 @mlv_host_add(i64 %a, i64 %b)
    #|  ret i64 %s
    #|}
    #|
    #|define i32 @add32(i32 %a, i32 %b) {
    #|entry:
    #|  %s = add i32 %a, %b
    #|  ret i32 %s
    #|}
  jit.add_ir("jit_demo", ir_text)
  let fib_sym = jit.lookup_symbol("fib").unwrap()
  assert_eq(jit.call_i64_1(fib_sym, 10L), 55L)
  let add_sym = jit.lookup_symbol("add32").unwrap()
  assert_eq(jit.call_i32_2(add_sym, 19, 23), 42)
  jit.close()
}
