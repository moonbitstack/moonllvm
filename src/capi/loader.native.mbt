// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#borrow(path, out_ver)
extern "C" fn mlv_probe(path : Bytes, out_ver : FixedArray[Int32]) -> Int32 = "mlv_probe"

///|
#borrow(path)
extern "C" fn mlv_probe_path(path : Bytes) -> Bytes = "mlv_probe_path"

///|
#borrow(path)
extern "C" fn mlv_version_packed(path : Bytes) -> Int32 = "mlv_version_packed"

///|
#borrow(ir, path)
extern "C" fn mlv_verify_ll(ir : Bytes, path : Bytes) -> Bytes = "mlv_verify_ll"

///|
#borrow(ir, path)
extern "C" fn mlv_write_bc_from_ll(ir : Bytes, path : Bytes) -> Bytes = "mlv_write_bc_from_ll"

///|
#borrow(bc, path)
extern "C" fn mlv_print_from_bc(bc : Bytes, path : Bytes) -> Bytes = "mlv_print_from_bc"

///|
#borrow(ir, passes, triple, path)
extern "C" fn mlv_run_passes(
  ir : Bytes,
  passes : Bytes,
  triple : Bytes,
  verify_each : Int32,
  loop_vec : Int32,
  slp_vec : Int32,
  unroll : Int32,
  path : Bytes,
) -> Bytes = "mlv_run_passes"

///|
#borrow(path)
extern "C" fn mlv_host_str(kind : Int32, path : Bytes) -> Bytes = "mlv_host_str"

///|
#borrow(ir, triple, cpu, feat, path)
extern "C" fn mlv_emit_target(
  ir : Bytes,
  triple : Bytes,
  cpu : Bytes,
  feat : Bytes,
  opt_level : Int32,
  reloc : Int32,
  code_model : Int32,
  emit_kind : Int32,
  path : Bytes,
) -> Bytes = "mlv_emit_target"

///|
#borrow(code, triple, cpu, feat, path)
extern "C" fn mlv_disasm(
  code : Bytes,
  triple : Bytes,
  cpu : Bytes,
  feat : Bytes,
  pc : UInt64,
  path : Bytes,
) -> Bytes = "mlv_disasm"

///|
#borrow(path)
extern "C" fn mlv_jit_create(path : Bytes) -> UInt64 = "mlv_jit_create"

///|
#borrow(ir)
extern "C" fn mlv_jit_add_ir(handle : UInt64, ir : Bytes) -> Int32 = "mlv_jit_add_ir"

///|
#borrow(name)
extern "C" fn mlv_jit_define_abs(
  handle : UInt64,
  name : Bytes,
  addr : UInt64,
) -> Int32 = "mlv_jit_define_abs"

///|
#borrow(name)
extern "C" fn mlv_jit_lookup(handle : UInt64, name : Bytes) -> UInt64 = "mlv_jit_lookup"

///|
extern "C" fn mlv_jit_call_i64_0(addr : UInt64) -> Int64 = "mlv_jit_call_i64_0"

///|
extern "C" fn mlv_jit_call_i64_1(addr : UInt64, a : Int64) -> Int64 = "mlv_jit_call_i64_1"

///|
extern "C" fn mlv_jit_call_i64_2(addr : UInt64, a : Int64, b : Int64) -> Int64 = "mlv_jit_call_i64_2"

///|
extern "C" fn mlv_jit_call_i32_2(addr : UInt64, a : Int32, b : Int32) -> Int32 = "mlv_jit_call_i32_2"

///|
extern "C" fn mlv_jit_dispose(handle : UInt64) -> Unit = "mlv_jit_dispose"

///|
extern "C" fn mlv_host_add_addr() -> UInt64 = "mlv_host_add_addr"

///|
pub fn native_candidate_libs() -> Array[String] {
  [
    "libLLVM-21.so", "libLLVM-22.so", "libLLVM-20.so", "libLLVM-19.so", "libLLVM-18.so",
    "/usr/lib/llvm-21/lib/libLLVM.so", "libLLVM.so", "libLLVM.dylib", "/opt/homebrew/opt/llvm/lib/libLLVM.dylib",
    "LLVM-C.dll",
  ]
}

///|
pub fn loader_target_kind() -> String {
  "native-dlopen"
}

///|
pub fn probe_runtime_lib(
  explicit_path : String,
) -> (Bool, String, Int32, Int32) {
  let path_b = str_to_utf8(explicit_path)
  let ver : FixedArray[Int32] = [0]
  if mlv_probe(path_b, ver) == 0 {
    return (false, "", 0, 0)
  }
  let found = utf8_to_str(mlv_probe_path(path_b))
  let packed = mlv_version_packed(path_b)
  (true, found, (packed >> 16) & 0xFFFF, (packed >> 8) & 0xFF)
}

///|
pub fn capi_verify_ll_raw(ir_text : String, lib_path : String) -> String {
  utf8_to_str(mlv_verify_ll(str_to_utf8(ir_text), str_to_utf8(lib_path)))
}

///|
pub fn capi_write_bc_raw(ir_text : String, lib_path : String) -> Bytes {
  mlv_write_bc_from_ll(str_to_utf8(ir_text), str_to_utf8(lib_path))
}

///|
pub fn capi_print_from_bc_raw(bc : Bytes, lib_path : String) -> String {
  utf8_to_str(mlv_print_from_bc(bc, str_to_utf8(lib_path)))
}

///|
pub fn capi_run_passes_raw(
  ir_text : String,
  passes : String,
  triple : String,
  verify_each : Bool,
  loop_vec : Bool,
  slp_vec : Bool,
  unroll : Bool,
  lib_path : String,
) -> String {
  utf8_to_str(
    mlv_run_passes(
      str_to_utf8(ir_text),
      str_to_utf8(passes),
      str_to_utf8(triple),
      if verify_each {
        1
      } else {
        0
      },
      if loop_vec {
        1
      } else {
        0
      },
      if slp_vec {
        1
      } else {
        0
      },
      if unroll {
        1
      } else {
        0
      },
      str_to_utf8(lib_path),
    ),
  )
}

///|
pub fn capi_host_str(kind : Int32, lib_path : String) -> String {
  utf8_to_str(mlv_host_str(kind, str_to_utf8(lib_path)))
}

///|
pub fn capi_emit_target_raw(
  ir_text : String,
  triple : String,
  cpu : String,
  feat : String,
  opt_level : Int32,
  reloc : Int32,
  code_model : Int32,
  emit_kind : Int32,
  lib_path : String,
) -> Bytes {
  mlv_emit_target(
    str_to_utf8(ir_text),
    str_to_utf8(triple),
    str_to_utf8(cpu),
    str_to_utf8(feat),
    opt_level,
    reloc,
    code_model,
    emit_kind,
    str_to_utf8(lib_path),
  )
}

///|
pub fn capi_disasm_raw(
  code : Bytes,
  triple : String,
  cpu : String,
  feat : String,
  pc : UInt64,
  lib_path : String,
) -> String {
  utf8_to_str(
    mlv_disasm(
      code,
      str_to_utf8(triple),
      str_to_utf8(cpu),
      str_to_utf8(feat),
      pc,
      str_to_utf8(lib_path),
    ),
  )
}

///|
pub fn capi_jit_create(lib_path : String) -> UInt64 {
  mlv_jit_create(str_to_utf8(lib_path))
}

///|
pub fn capi_jit_add_ir(handle : UInt64, ir_text : String) -> Int32 {
  mlv_jit_add_ir(handle, str_to_utf8(ir_text))
}

///|
pub fn capi_jit_define_abs(
  handle : UInt64,
  name : String,
  addr : UInt64,
) -> Int32 {
  mlv_jit_define_abs(handle, str_to_utf8(name), addr)
}

///|
pub fn capi_jit_lookup(handle : UInt64, name : String) -> UInt64 {
  mlv_jit_lookup(handle, str_to_utf8(name))
}

///|
pub fn capi_jit_call_i64_0(addr : UInt64) -> Int64 {
  mlv_jit_call_i64_0(addr)
}

///|
pub fn capi_jit_call_i64_1(addr : UInt64, a : Int64) -> Int64 {
  mlv_jit_call_i64_1(addr, a)
}

///|
pub fn capi_jit_call_i64_2(addr : UInt64, a : Int64, b : Int64) -> Int64 {
  mlv_jit_call_i64_2(addr, a, b)
}

///|
pub fn capi_jit_call_i32_2(addr : UInt64, a : Int32, b : Int32) -> Int32 {
  mlv_jit_call_i32_2(addr, a, b)
}

///|
pub fn capi_jit_dispose(handle : UInt64) -> Unit {
  mlv_jit_dispose(handle)
}

///|
pub fn capi_host_add_addr() -> UInt64 {
  mlv_host_add_addr()
}
