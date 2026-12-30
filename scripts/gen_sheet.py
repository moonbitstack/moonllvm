#!/usr/bin/env python3
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
PKGS = [
    ("root", "Unified facade, LlvmConfig, BitcodeLimits, LlvmError"),
    ("ir", "Modern LLVM 21 types, opaque pointers, scalable vectors, 65+ instructions, intrinsics"),
    ("build", "Arena Context, phantom Value[K], IrBuilder, ValueFold, pure DataLayout"),
    ("asm", "moonpsec-backed .ll lexer, parse_ll, deterministic print_ll"),
    ("bitcode", "moonvar-backed Bitstream (BitStream), write_bc, parse_bc"),
    ("debug", "DWARF v5 DiBuilder and LLVM 19+ #dbg_value/#dbg_declare records"),
    ("verify", "Cooper-Harvey-Kennedy DomTree and SSA/phi/terminator verifier"),
    ("capi", "Zero-hardlink runtime libLLVM probe, ContextRef/ModuleRef, bridge"),
    ("pass", "IrRewrite canonicalizer and New Pass Manager PassPipeline"),
    ("target", "TargetMachine, link_modules, MC Disassembler, object magic detection"),
    ("orc", "ORC v2 LLJIT, SymbolResolver, ObjectMemory"),
    ("laws", "13 Z3-proved moon prove formal laws"),
]

def read_version():
    import re
    text = (ROOT / "moon.mod").read_text(encoding="utf-8")
    m = re.search(r'"version"\s*:\s*"([^"]+)"', text)
    return m.group(1) if m else "0.0.1"

def main():
    DOCS.mkdir(parents=True, exist_ok=True)
    version = read_version()
    sheet = {"name": "moonllvm", "version": version, "packages": len(PKGS)}
    (DOCS / "sheet.json").write_text(json.dumps(sheet, indent=2) + "\n", encoding="utf-8")
    rows = "\n".join(
        f"<tr><td><code>{p}</code></td><td>{d}</td></tr>" for p, d in PKGS
    )
    html = f"""<!doctype html>
<html lang="en" data-theme="system">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>moonllvm — MoonBit LLVM 21 IR &amp; Bitcode</title>
  <link rel="stylesheet" href="style.css">
</head>
<body>
  <header>
    <a class="brand" href="index.html">
      <svg width="24" height="24" viewBox="0 0 24 24" aria-hidden="true"><rect x="3" y="3" width="18" height="18" rx="5" fill="none" stroke="currentColor" stroke-width="2"/><path d="M8 8v8h4M14 8l2 8 2-8" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>
      <span>moonllvm v{version}</span>
    </a>
    <nav>
      <a class="active" href="index.html" data-en="Overview" data-zh="概览">Overview</a>
      <a href="guide.html" data-en="Guide" data-zh="指南">Guide</a>
      <a href="api.html" data-en="API" data-zh="接口">API</a>
      <a href="showcase.html" data-en="Showcase" data-zh="示例">Showcase</a>
      <a href="https://github.com/moonbitstack/moonllvm" data-en="GitHub" data-zh="仓库">GitHub</a>
      <button id="theme-btn" type="button">Theme: system</button>
      <button id="lang-btn" type="button">ZH</button>
    </nav>
  </header>
  <main>
    <section class="card">
      <h1 data-en="Pure MoonBit LLVM 21 IR, Bitcode &amp; Optional libLLVM" data-zh="纯 MoonBit LLVM 21 IR、位流与可选动态 libLLVM">Pure MoonBit LLVM 21 IR, Bitcode &amp; Optional libLLVM</h1>
      <p class="muted" data-en="Four-target pure core (wasm, wasm-gc, js, native) paired with zero-hardlink optional runtime libLLVM-18..21+ bindings." data-zh="四目标纯 MoonBit 内核（wasm、wasm-gc、js、native），配零硬链可选运行期 libLLVM-18..21+ 绑定。">Four-target pure core (wasm, wasm-gc, js, native) paired with zero-hardlink optional runtime libLLVM-18..21+ bindings.</p>
    </section>
    <section class="card">
      <h2 data-en="12 Subpackages" data-zh="12 个子包">12 Subpackages</h2>
      <table>
        <thead><tr><th>Package</th><th>Responsibility</th></tr></thead>
        <tbody>{rows}</tbody>
      </table>
    </section>
  </main>
  <footer>moonbitstack/moonllvm · Apache-2.0</footer>
  <script src="main.js"></script>
</body>
</html>
"""
    (DOCS / "index.html").write_text(html, encoding="utf-8")

if __name__ == "__main__":
    main()
