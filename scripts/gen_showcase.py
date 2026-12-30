#!/usr/bin/env python3
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"

def read_version() -> str:
    m = re.search(r'^version\s*=\s*"([^"]+)"', (ROOT / "moon.mod").read_text(encoding="utf-8"), re.M)
    return m.group(1) if m else "0.0.0"

def main():
    version = read_version()
    page = f"""<!doctype html>
<html lang="en" data-theme="system">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>moonllvm Showcase</title>
  <link rel="stylesheet" href="style.css">
</head>
<body>
  <header>
    <a class="brand" href="index.html"><span>moonllvm v{version}</span></a>
    <nav>
      <a href="index.html" data-en="Overview" data-zh="概览">Overview</a>
      <a href="guide.html" data-en="Guide" data-zh="指南">Guide</a>
      <a href="api.html" data-en="API" data-zh="接口">API</a>
      <a class="active" href="showcase.html" data-en="Showcase" data-zh="示例">Showcase</a>
      <a href="https://github.com/moonbitstack/moonllvm" data-en="GitHub" data-zh="仓库">GitHub</a>
      <button id="theme-btn" type="button">Theme: system</button>
      <button id="lang-btn" type="button">ZH</button>
    </nav>
  </header>
  <main>
    <section class="card">
      <h1 data-en="Build, Verify, Print .ll &amp; Write .bc" data-zh="构建、校验、打印 .ll 与写出 .bc">Build, Verify, Print .ll &amp; Write .bc</h1>
      <pre><code>let ctx = @moonllvm.Context::new()
let m = ctx.create_module("demo", target_triple="x86_64-unknown-linux-gnu")
let f = @moonllvm.Func::new("add1", @moonllvm.i32_ty(), [@moonllvm.Param::new(@moonllvm.i32_ty(), name="x")])
m.add_func(f)
let entry = f.add_block("entry")
let b = @moonllvm.IrBuilder::new()
b.position_at_end(f, entry)
let sum = b.build_add(@moonllvm.int_val(@moonllvm.Param(0, "x", @moonllvm.i32_ty())), ctx.i32_const(1), nsw=true)
b.build_ret(Some(sum.operand()))
let diags = @moonllvm.verify_module(m)
let ll_text = @moonllvm.print_ll(m)
let bc_bytes = @moonllvm.write_bc(m)</code></pre>
    </section>
    <section class="card">
      <h2 data-en="DataLayout ABI Offsets" data-zh="DataLayout ABI 偏移计算">DataLayout ABI Offsets</h2>
      <pre><code>let x64 = @moonllvm.DataLayout::x86_64_linux()
let offsets = x64.struct_offsets([@moonllvm.i8_ty(), @moonllvm.i32_ty(), @moonllvm.i8_ty(), @moonllvm.i64_ty()], false)
// [0, 4, 8, 16]</code></pre>
    </section>
  </main>
  <footer>moonbitstack/moonllvm · Apache-2.0</footer>
  <script src="main.js"></script>
</body>
</html>
"""
    (DOCS / "showcase.html").write_text(page, encoding="utf-8")

if __name__ == "__main__":
    main()
