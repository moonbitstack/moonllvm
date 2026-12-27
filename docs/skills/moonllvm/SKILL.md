---
name: moonllvm
description: Use moonbitstack/moonllvm for pure MoonBit LLVM 21 IR building, DataLayout ABI queries, .ll assembly parsing/printing, .bc bitcode encoding/decoding, DWARF v5 DIBuilder metadata, SSA verification, and optional zero-hardlink dynamic libLLVM bindings.
---

# moonllvm

## Core Workflow

1. Create a `Context` and `Module` with `ctx.create_module("demo", target_triple="x86_64-unknown-linux-gnu")`.
2. Add a `Func` and `Block`, then emit phantom-typed SSA instructions with `IrBuilder`.
3. Run `verify_module(m)` to check dominators, terminators, and phi predecessor parity.
4. Emit LLVM text with `print_ll(m)` or binary bitcode with `write_bc(m)`.
5. Optionally probe runtime `libLLVM` with `probe_llvm(lib_path=...)` — pure builds never require `-lLLVM`.

## Example

```moonbit
let ctx = @moonllvm.Context::new()
let m = ctx.create_module("demo")
let f = @moonllvm.Func::new("add1", @moonllvm.i32_ty(), [@moonllvm.Param::new(@moonllvm.i32_ty(), name="x")])
m.add_func(f)
let entry = f.add_block("entry")
let b = @moonllvm.IrBuilder::new()
b.position_at_end(f, entry)
let sum = b.build_add(@moonllvm.int_val(@moonllvm.Operand::Param(0, "x", @moonllvm.i32_ty())), ctx.i32_const(1), nsw=true)
b.build_ret(Some(sum.operand()))
```
