// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) enum RelocMode {
  Default
  Static
  Pic
  DynamicNoPic
}

///|
fn RelocMode::to_int(self : RelocMode) -> Int32 {
  match self {
    Default => 0
    Static => 1
    Pic => 2
    DynamicNoPic => 3
  }
}

///|
pub(all) enum CodeModel {
  Default
  JitDefault
  Tiny
  Small
  Kernel
  Medium
  Large
}

///|
fn CodeModel::to_int(self : CodeModel) -> Int32 {
  match self {
    Default => 0
    JitDefault => 1
    Tiny => 2
    Small => 3
    Kernel => 4
    Medium => 5
    Large => 6
  }
}

///|
pub(all) enum EmitKind {
  AssemblyFile
  ObjectFile
}

///|
fn EmitKind::to_int(self : EmitKind) -> Int32 {
  match self {
    AssemblyFile => 0
    ObjectFile => 1
  }
}

///|
/// Cross-compilation target configuration wrapping `LLVMTargetMachineRef`.
pub(all) struct TargetMachine {
  triple : String
  cpu : String
  features : String
  reloc : RelocMode
  code_model : CodeModel
  opt_level : Int32
}

///|
pub fn TargetMachine::new(
  triple : String,
  cpu~ : String = "generic",
  features~ : String = "",
  reloc~ : RelocMode = Default,
  code_model~ : CodeModel = Default,
  opt_level~ : Int32 = 2,
) -> TargetMachine {
  { triple, cpu, features, reloc, code_model, opt_level, }
}

///|
pub fn host_triple(lib_path~ : String = "") -> String {
  @capi.capi_host_str(0, lib_path)
}

///|
pub fn host_cpu_name(lib_path~ : String = "") -> String {
  @capi.capi_host_str(1, lib_path)
}

///|
pub fn host_cpu_features(lib_path~ : String = "") -> String {
  @capi.capi_host_str(2, lib_path)
}

///|
/// Return the default target triple strings supported across MoonStack.
pub fn supported_triples() -> Array[String] {
  [
    "x86_64-unknown-linux-gnu", "aarch64-apple-darwin", "riscv64gc-unknown-linux-gnu",
    "wasm32-unknown-unknown",
  ]
}

///|
/// Emit object (`.o`) or assembly (`.s`) bytes directly from textual `.ll` IR via `libLLVM`.
pub fn TargetMachine::emit_ir_to_bytes(
  self : TargetMachine,
  ir_text : String,
  kind : EmitKind,
  lib_path~ : String = "",
) -> Bytes raise @capi.CapiError {
  let info = @capi.probe_llvm(lib_path~)
  if !info.available {
    raise @capi.LlvmUnavailable(
      "TargetMachine('\{self.triple}') emission requires runtime libLLVM",
    )
  }
  let out = @capi.capi_emit_target_raw(
    ir_text,
    self.triple,
    self.cpu,
    self.features,
    self.opt_level,
    self.reloc.to_int(),
    self.code_model.to_int(),
    kind.to_int(),
    lib_path,
  )
  if out.is_empty() {
    raise @capi.VerifyFailed(
      "TargetMachine('\{self.triple}') failed to emit target buffer",
    )
  }
  out
}

///|
/// Emit object or assembly bytes from an `@ir.Module` via runtime `libLLVM` `TargetMachine`.
pub fn TargetMachine::emit_to_bytes(
  self : TargetMachine,
  m : @ir.Module,
  kind : EmitKind,
  lib_path~ : String = "",
) -> Bytes raise @capi.CapiError {
  self.emit_ir_to_bytes(@asm.print_ll(m), kind, lib_path~)
}

///|
/// Link `src` module into `dst` (pure structural merge for declarations/definitions).
pub fn link_modules(dst : @ir.Module, src : @ir.Module) -> Unit {
  for g in src.globals {
    if dst.get_global(g.name) is None {
      dst.add_global(g)
    }
  }
  for f in src.funcs {
    if dst.get_func(f.name) is None {
      dst.add_func(f)
    }
  }
}
