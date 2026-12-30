# moonllvm

Pure MoonBit LLVM 21 IR, `.ll` assembly parser/printer, `.bc` bitcode codec, DWARF v5 `DIBuilder`, `DataLayout` ABI calculator, SSA verifier, and optional zero-hardlink runtime `libLLVM-18..21+` bindings (`New PassManager`, `TargetMachine`, `ORC v2 LLJIT`, `MC` disassembler).

## Packages

| Package | Role |
| :---: | :---: |
| `moonbitstack/moonllvm` | Unified root facade, `LlvmConfig`, `BitcodeLimits`, `LlvmError` |
| `ir` | Modern LLVM 21 types, opaque pointers, scalable vectors, 65+ instructions, intrinsics, module |
| `build` | Arena-backed `Context`, phantom-typed `Value[K]`, `IrBuilder`, `ValueFold`, `DataLayout` |
| `asm` | `@moonpsec`-backed `.ll` lexer, parser (`parse_ll`), deterministic printer (`print_ll`) |
| `bitcode` | `@moonvar`-backed Bitstream container (`BitStream`), `write_bc`, `parse_bc` |
| `debug` | DWARF v5 `DiBuilder` and LLVM 19+ `#dbg_value`/`#dbg_declare` records |
| `verify` | Cooper-Harvey-Kennedy `DomTree` and SSA/terminator/phi verifier |
| `capi` | Zero-hardlink runtime `libLLVM` probe, `ContextRef`/`ModuleRef`, pure-to-CAPI bridge |
| `pass` | `IrRewrite` canonicalization pass and New Pass Manager `PassPipeline` |
| `target` | Cross-compilation `TargetMachine`, `link_modules`, `Disassembler`, magic detection |
| `orc` | `ORC v2 LLJIT`, `SymbolResolver`, `ObjectMemory` |
| `laws` | 13 Z3-proved `moon prove` formal laws |

## Conformance

CI runs a dedicated `conformance` job on `ubuntu-26.04` against system LLVM tools and Z3:

- `python3 scripts/verify_llvm_cli.py`: assembles sample LLVM IR with `llvm-as`, round-trips through `llvm-dis`, validates with `opt -passes=verify`, and verifies `opt -passes=default<O3>` folds the memory round-trip to `ret i64 42`.
- `moon prove src/laws`: proves the 13 formal laws in `src/laws` with Z3.

## License

Apache-2.0
