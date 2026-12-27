// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) struct JitSymbol {
  name : String
  address : UInt64
}

///|
/// `ORC v2` `LLJIT` handle backed by runtime `libLLVM` via `dlopen`/`LoadLibrary`.
pub struct OrcJit {
  handle : UInt64
  symbols : SymbolTable
  cache : MemCache
  modules : Array[String]
  mut closed : Bool
}

///|
/// Create a live `ORC v2 LLJIT` instance, returning `LlvmUnavailable` if `libLLVM` is absent.
pub fn create_lljit(lib_path~ : String = "") -> OrcJit raise @capi.CapiError {
  let info = @capi.probe_llvm(lib_path~)
  if !info.available {
    raise @capi.LlvmUnavailable("ORC v2 LLJIT requires runtime libLLVM")
  }
  let handle = @capi.capi_jit_create(lib_path)
  if handle == 0UL {
    raise @capi.LlvmUnavailable("LLVMOrcCreateLLJIT failed to initialize")
  }
  {
    handle,
    symbols: SymbolTable::new(),
    cache: MemCache::new(),
    modules: [],
    closed: false,
  }
}

///|
/// Define an absolute host symbol inside the main `JITDylib` via `LLVMOrcAbsoluteSymbols`.
pub fn OrcJit::define_absolute(
  self : OrcJit,
  name : String,
  addr : UInt64,
) -> Unit raise @capi.CapiError {
  self.symbols.set(name, addr)
  if @capi.capi_jit_define_abs(self.handle, name, addr) != 0 {
    raise @capi.VerifyFailed("LLVMOrcJITDylibDefine failed for '\{name}'")
  }
}

///|
/// Compile and add textual LLVM `.ll` IR directly into the live `ORC v2 LLJIT`.
pub fn OrcJit::add_ir(
  self : OrcJit,
  name : String,
  ir_text : String,
) -> Unit raise @capi.CapiError {
  if @capi.capi_jit_add_ir(self.handle, ir_text) != 0 {
    raise @capi.VerifyFailed("LLVMOrcLLJITAddLLVMIRModule failed for '\{name}'")
  }
  self.modules.push(name)
}

///|
/// Compile and add a pure `@ir.Module` into the live `ORC v2 LLJIT`.
pub fn OrcJit::add_module(
  self : OrcJit,
  m : @ir.Module,
) -> Unit raise @capi.CapiError {
  self.add_ir(m.name, @asm.print_ll(m))
}

///|
/// Look up a compiled function/symbol address inside `LLJIT`.
pub fn OrcJit::lookup_symbol(self : OrcJit, name : String) -> JitSymbol? {
  let addr = @capi.capi_jit_lookup(self.handle, name)
  if addr != 0UL {
    return Some({ name, address: addr, })
  }
  match SymbolResolver::resolve_symbol(self.symbols, name) {
    Some(address) => Some({ name, address, })
    None => None
  }
}

///|
pub fn OrcJit::call_i64_0(_self : OrcJit, sym : JitSymbol) -> Int64 {
  @capi.capi_jit_call_i64_0(sym.address)
}

///|
pub fn OrcJit::call_i64_1(_self : OrcJit, sym : JitSymbol, a : Int64) -> Int64 {
  @capi.capi_jit_call_i64_1(sym.address, a)
}

///|
pub fn OrcJit::call_i64_2(
  _self : OrcJit,
  sym : JitSymbol,
  a : Int64,
  b : Int64,
) -> Int64 {
  @capi.capi_jit_call_i64_2(sym.address, a, b)
}

///|
pub fn OrcJit::call_i32_2(
  _self : OrcJit,
  sym : JitSymbol,
  a : Int32,
  b : Int32,
) -> Int32 {
  @capi.capi_jit_call_i32_2(sym.address, a, b)
}

///|
/// Return the native address of the built-in test helper `int64_t(int64_t, int64_t)`.
pub fn host_add_addr() -> UInt64 {
  @capi.capi_host_add_addr()
}

///|
pub fn OrcJit::close(self : OrcJit) -> Unit {
  if !self.closed {
    @capi.capi_jit_dispose(self.handle)
    self.closed = true
  }
}
