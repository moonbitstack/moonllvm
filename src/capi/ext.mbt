// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Verify a `ModuleRef` via real `LLVMVerifyModule` when runtime `libLLVM` is available.
pub fn verify_module_capi(
  m : ModuleRef,
  lib_path~ : String = "",
) -> Unit raise CapiError {
  let info = probe_llvm(lib_path~)
  if !info.available {
    raise LlvmUnavailable("LLVMVerifyModule requires runtime libLLVM")
  }
  if m.closed {
    raise VerifyFailed("cannot verify closed ModuleRef")
  }
  let msg = capi_verify_ll_raw(m.ir_text, lib_path)
  if msg == "UNAVAILABLE" {
    raise LlvmUnavailable("LLVMVerifyModule requires runtime libLLVM")
  }
  if !msg.is_empty() {
    raise VerifyFailed(msg)
  }
}

///|
/// Compile textual LLVM IR to official `.bc` bitcode bytes via `libLLVM`.
pub fn write_bitcode_capi(m : ModuleRef, lib_path~ : String = "") -> Bytes {
  let real_bc = capi_write_bc_raw(m.ir_text, lib_path)
  if !real_bc.is_empty() {
    real_bc
  } else {
    m.bc_bytes
  }
}

///|
/// Parse official `.bc` bitcode bytes to LLVM IR text via `LLVMParseBitcodeInContext2`.
pub fn print_ir_from_bitcode_capi(
  bc : Bytes,
  lib_path~ : String = "",
) -> String raise CapiError {
  let info = probe_llvm(lib_path~)
  if !info.available {
    raise LlvmUnavailable("LLVMParseBitcodeInContext2 requires runtime libLLVM")
  }
  let txt = capi_print_from_bc_raw(bc, lib_path)
  if txt.is_empty() {
    raise VerifyFailed("failed to parse bitcode via libLLVM")
  }
  txt
}
