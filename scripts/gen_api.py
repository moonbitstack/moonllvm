#!/usr/bin/env python3
import html
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
SRC = ROOT / "src"

def read_version() -> str:
    m = re.search(r'^version\s*=\s*"([^"]+)"', (ROOT / "moon.mod").read_text(encoding="utf-8"), re.M)
    return m.group(1) if m else "0.0.0"

def collect_decls(mbti: Path):
    lines = []
    for raw in mbti.read_text(encoding="utf-8").splitlines():
        s = raw.strip()
        if s.startswith("#derive") or s.startswith("pub impl ") or s.startswith("//"):
            continue
        if s.startswith("pub ") or s.startswith("pub("):
            lines.append(s)
    return lines

def main():
    version = read_version()
    sections = []
    total = 0
    for mbti in sorted(SRC.rglob("pkg.generated.mbti")):
        rel = mbti.parent.relative_to(SRC)
        pkg_name = "root" if str(rel) == "." else str(rel).replace("\\", "/")
        decls = collect_decls(mbti)
        total += len(decls)
        body = "\n".join(html.escape(d) for d in decls)
        sections.append(
            f'<section class="card"><h2><code>{pkg_name}</code> ({len(decls)})</h2><pre><code>{body}</code></pre></section>'
        )
    page = f"""<!doctype html>
<html lang="en" data-theme="system">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <title>moonllvm API Reference</title>
  <link rel="stylesheet" href="style.css">
</head>
<body>
  <header>
    <a class="brand" href="index.html"><span>moonllvm v{version}</span></a>
    <nav>
      <a href="index.html" data-en="Overview" data-zh="概览">Overview</a>
      <a href="guide.html" data-en="Guide" data-zh="指南">Guide</a>
      <a class="active" href="api.html" data-en="API" data-zh="接口">API</a>
      <a href="showcase.html" data-en="Showcase" data-zh="示例">Showcase</a>
      <a href="https://github.com/moonbitstack/moonllvm" data-en="GitHub" data-zh="仓库">GitHub</a>
      <button id="theme-btn" type="button">Theme: system</button>
      <button id="lang-btn" type="button">ZH</button>
    </nav>
  </header>
  <main>
    <section class="card">
      <h1 data-en="Generated API Reference" data-zh="自动生成接口参考">Generated API Reference</h1>
      <p class="muted">{total} public declarations extracted from <code>pkg.generated.mbti</code>.</p>
    </section>
    {''.join(sections)}
  </main>
  <footer>moonbitstack/moonllvm · Apache-2.0</footer>
  <script src="main.js"></script>
</body>
</html>
"""
    (DOCS / "api.html").write_text(page, encoding="utf-8")

if __name__ == "__main__":
    main()
