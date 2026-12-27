// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) struct DisasmInst {
  address : UInt64
  size : Int32
  mnemonic : String
}

///|
pub(all) struct BinarySection {
  name : String
  address : UInt64
  size : UInt64
}

///|
/// MC disassembler handle wrapping `LLVMCreateDisasmCPUFeatures` / `LLVMDisasmInstruction`.
pub(all) struct Disassembler {
  triple : String
  cpu : String
  features : String
}

///|
pub fn Disassembler::new(
  triple : String,
  cpu~ : String = "generic",
  features~ : String = "",
) -> Disassembler {
  { triple, cpu, features, }
}

///|
fn parse_u64_dec(s : String) -> UInt64 {
  let mut v = 0UL
  for ch in s {
    if ch >= '0' && ch <= '9' {
      v = v * 10UL + (ch.to_int() - '0'.to_int()).to_uint64()
    }
  }
  v
}

///|
pub fn Disassembler::disasm(
  self : Disassembler,
  code : Bytes,
  pc~ : UInt64 = 0UL,
  lib_path~ : String = "",
) -> Array[DisasmInst] raise @capi.CapiError {
  let info = @capi.probe_llvm(lib_path~)
  if !info.available {
    raise @capi.LlvmUnavailable(
      "MC Disassembler('\{self.triple}') requires runtime libLLVM",
    )
  }
  let raw = @capi.capi_disasm_raw(
    code,
    self.triple,
    self.cpu,
    self.features,
    pc,
    lib_path,
  )
  let out : Array[DisasmInst] = []
  for line_v in raw.split("\n") {
    let line = line_v.to_owned()
    if line.is_empty() {
      continue
    }
    let parts : Array[String] = []
    for p in line.split("\t") {
      parts.push(p.to_owned())
    }
    if parts.length() >= 3 {
      let addr = parse_u64_dec(parts[0])
      let sz = parse_u64_dec(parts[1]).to_int()
      let mnem = parts[2].trim().to_owned()
      out.push({ address: addr, size: sz, mnemonic: mnem, })
    }
  }
  out
}

///|
/// Inspect ELF/Mach-O/COFF/Wasm magic headers purely in MoonBit.
pub fn detect_object_format(bytes : Bytes) -> String {
  if bytes.length() < 4 {
    return "unknown"
  }
  if bytes[0] == 0x7F &&
    bytes[1] == b'E' &&
    bytes[2] == b'L' &&
    bytes[3] == b'F' {
    "elf"
  } else if bytes[0] == 0x00 &&
    bytes[1] == b'a' &&
    bytes[2] == b's' &&
    bytes[3] == b'm' {
    "wasm"
  } else if bytes[0] == 0xCF &&
    bytes[1] == 0xFA &&
    bytes[2] == 0xED &&
    bytes[3] == 0xFE {
    "macho64"
  } else if bytes[0] == b'M' && bytes[1] == b'Z' {
    "pe-coff"
  } else if (bytes[0] == 0x64 && bytes[1] == 0x86) ||
    (bytes[0] == 0x64 && bytes[1] == 0xAA) ||
    (bytes[0] == 0x4C && bytes[1] == 0x01) {
    "coff"
  } else {
    "unknown"
  }
}
