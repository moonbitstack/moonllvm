// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Convert a MoonBit string to UTF-8 bytes for C FFI without UTF-16 layout assumptions.
pub fn str_to_utf8(s : String) -> Bytes {
  let out : Array[Byte] = []
  for ch in s {
    let cp = ch.to_int()
    if cp < 0x80 {
      out.push(cp.to_byte())
    } else if cp < 0x800 {
      out.push((0xC0 | (cp >> 6)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    } else if cp < 0x10000 {
      out.push((0xE0 | (cp >> 12)).to_byte())
      out.push((0x80 | ((cp >> 6) & 0x3F)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    } else {
      out.push((0xF0 | (cp >> 18)).to_byte())
      out.push((0x80 | ((cp >> 12) & 0x3F)).to_byte())
      out.push((0x80 | ((cp >> 6) & 0x3F)).to_byte())
      out.push((0x80 | (cp & 0x3F)).to_byte())
    }
  }
  Bytes::from_array(out)
}

///|
/// Decode UTF-8 bytes returned by C FFI into a MoonBit string.
pub fn utf8_to_str(b : Bytes) -> String {
  let buf = StringBuilder()
  let n = b.length()
  let mut i = 0
  while i < n {
    let b0 = b[i].to_int()
    if b0 < 0x80 {
      buf.write_char(b0.unsafe_to_char())
      i = i + 1
    } else if (b0 & 0xE0) == 0xC0 && i + 1 < n {
      let cp = ((b0 & 0x1F) << 6) | (b[i + 1].to_int() & 0x3F)
      buf.write_char(cp.unsafe_to_char())
      i = i + 2
    } else if (b0 & 0xF0) == 0xE0 && i + 2 < n {
      let cp = ((b0 & 0x0F) << 12) |
        ((b[i + 1].to_int() & 0x3F) << 6) |
        (b[i + 2].to_int() & 0x3F)
      buf.write_char(cp.unsafe_to_char())
      i = i + 3
    } else if (b0 & 0xF8) == 0xF0 && i + 3 < n {
      let cp = ((b0 & 0x07) << 18) |
        ((b[i + 1].to_int() & 0x3F) << 12) |
        ((b[i + 2].to_int() & 0x3F) << 6) |
        (b[i + 3].to_int() & 0x3F)
      buf.write_char(cp.unsafe_to_char())
      i = i + 4
    } else {
      i = i + 1
    }
  }
  buf.to_string()
}

///|
/// Typed error returned when optional runtime `libLLVM` is unavailable or rejects IR.
pub(all) suberror CapiError {
  LlvmUnavailable(String)
  VerifyFailed(String)
}

///|
pub impl Show for CapiError with fn output(self, logger) {
  match self {
    LlvmUnavailable(m) => logger.write_string("LlvmUnavailable: \{m}")
    VerifyFailed(m) => logger.write_string("VerifyFailed: \{m}")
  }
}

///|
/// Runtime probe metadata returned by `probe_llvm`.
pub(all) struct LlvmRuntimeInfo {
  available : Bool
  target_kind : String
  lib_path : String
  version_major : Int32
  version_minor : Int32
}

///|
/// Probe runtime `libLLVM` via `dlopen`/`LoadLibrary` without failing compile/link.
pub fn probe_llvm(lib_path~ : String = "") -> LlvmRuntimeInfo {
  let (available, found, major, minor) = probe_runtime_lib(lib_path)
  {
    available,
    target_kind: loader_target_kind(),
    lib_path: found,
    version_major: major,
    version_minor: minor,
  }
}

///|
/// Opaque handle representing an `LLVMContextRef`.
pub struct ContextRef {
  lib_path : String
  mut closed : Bool
}

///|
/// Opaque handle representing an `LLVMModuleRef` snapshot.
pub struct ModuleRef {
  name : String
  ir_text : String
  bc_bytes : Bytes
  mut closed : Bool
}

///|
pub fn ContextRef::create(
  lib_path~ : String = "",
) -> ContextRef raise CapiError {
  let info = probe_llvm(lib_path~)
  if !info.available {
    raise LlvmUnavailable(
      "no runtime libLLVM loaded (set LLVM_SYS_LIB_PATH); pure-MoonBit IR/bitcode remain available",
    )
  }
  { lib_path: info.lib_path, closed: false, }
}

///|
pub fn ContextRef::close(self : ContextRef) -> Unit {
  self.closed = true
}

///|
pub fn ModuleRef::close(self : ModuleRef) -> Unit {
  self.closed = true
}
