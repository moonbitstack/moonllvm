// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Materialize a pure `@ir.Module` into a `ModuleRef` snapshot via in-memory `.ll`/`.bc`.
pub fn materialize_to_capi(m : @ir.Module) -> ModuleRef {
  let ir_text = @asm.print_ll(m)
  let bc_bytes = @bitcode.write_bc(m)
  { name: m.name, ir_text, bc_bytes, closed: false, }
}

///|
/// Import a `ModuleRef` back into a pure `@ir.Module` without touching the filesystem.
pub fn import_from_capi(ref_mod : ModuleRef) -> @ir.Module raise CapiError {
  if ref_mod.closed {
    raise VerifyFailed("cannot import closed ModuleRef")
  }
  @asm.parse_ll(ref_mod.ir_text) catch {
    e => raise VerifyFailed("failed to import IR from ModuleRef: \{e}")
  }
}
