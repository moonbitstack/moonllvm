name = "moonbitstack/moonllvm"

version = "0.0.1"

readme = "README.md"

repository = "https://github.com/moonbitstack/moonllvm"

license = "Apache-2.0"

keywords = [
  "llvm",
  "ir",
  "ssa",
  "bitcode",
  "bitstream",
  "dwarf",
  "debuginfo",
  "orc",
  "lljit",
  "jit",
  "compiler",
  "codegen",
  "optimizer",
  "pass-manager",
  "datalayout",
  "disassembler",
  "target",
  "mc",
  "verifier",
  "dominator",
  "opaque-pointer",
  "scalable-vector",
  "inkwell",
  "llvmlite",
  "llvm-sys",
  "llvm-ir",
  "llir",
  "wasm",
  "native",
]

description = "Pure MoonBit LLVM 21 IR, .ll assembly parser/printer, .bc bitcode codec, DWARF v5 DIBuilder, DataLayout, SSA verifier, and optional zero-hardlink dynamic libLLVM-18..21+ bindings (New PassManager, TargetMachine, ORC v2 LLJIT, MC disassembler)."

import {
  "moonbitstack/moonknob@0.5.0",
  "moonbitstack/moonnum@0.7.0",
  "moonbitstack/moonpsec@0.5.0",
  "moonbitstack/moonstl@0.8.0",
  "moonbitstack/moonvar@0.5.0",
  "moonbitstack/moonward@0.5.0",
}

source = "src"
