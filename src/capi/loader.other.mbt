// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub fn native_candidate_libs() -> Array[String] {
  []
}

///|
pub fn loader_target_kind() -> String {
  "pure-stub"
}

///|
pub fn probe_runtime_lib(
  _explicit_path : String,
) -> (Bool, String, Int32, Int32) {
  (false, "", 0, 0)
}

///|
pub fn capi_verify_ll_raw(_ir_text : String, _lib_path : String) -> String {
  "UNAVAILABLE"
}

///|
pub fn capi_write_bc_raw(_ir_text : String, _lib_path : String) -> Bytes {
  b""
}

///|
pub fn capi_print_from_bc_raw(_bc : Bytes, _lib_path : String) -> String {
  ""
}

///|
pub fn capi_run_passes_raw(
  _ir_text : String,
  _passes : String,
  _triple : String,
  _verify_each : Bool,
  _loop_vec : Bool,
  _slp_vec : Bool,
  _unroll : Bool,
  _lib_path : String,
) -> String {
  "ERR:UNAVAILABLE"
}

///|
pub fn capi_host_str(_kind : Int32, _lib_path : String) -> String {
  ""
}

///|
pub fn capi_emit_target_raw(
  _ir_text : String,
  _triple : String,
  _cpu : String,
  _feat : String,
  _opt_level : Int32,
  _reloc : Int32,
  _code_model : Int32,
  _emit_kind : Int32,
  _lib_path : String,
) -> Bytes {
  b""
}

///|
pub fn capi_disasm_raw(
  _code : Bytes,
  _triple : String,
  _cpu : String,
  _feat : String,
  _pc : UInt64,
  _lib_path : String,
) -> String {
  ""
}

///|
pub fn capi_jit_create(_lib_path : String) -> UInt64 {
  0UL
}

///|
pub fn capi_jit_add_ir(_handle : UInt64, _ir_text : String) -> Int32 {
  -1
}

///|
pub fn capi_jit_define_abs(
  _handle : UInt64,
  _name : String,
  _addr : UInt64,
) -> Int32 {
  -1
}

///|
pub fn capi_jit_lookup(_handle : UInt64, _name : String) -> UInt64 {
  0UL
}

///|
pub fn capi_jit_call_i64_0(_addr : UInt64) -> Int64 {
  0L
}

///|
pub fn capi_jit_call_i64_1(_addr : UInt64, _a : Int64) -> Int64 {
  0L
}

///|
pub fn capi_jit_call_i64_2(_addr : UInt64, _a : Int64, _b : Int64) -> Int64 {
  0L
}

///|
pub fn capi_jit_call_i32_2(_addr : UInt64, _a : Int32, _b : Int32) -> Int32 {
  0
}

///|
pub fn capi_jit_dispose(_handle : UInt64) -> Unit {
  ()
}

///|
pub fn capi_host_add_addr() -> UInt64 {
  0UL
}
