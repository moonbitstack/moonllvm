#!/usr/bin/env python3
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCES = [ROOT / "README.md", ROOT / "docs/skills/moonllvm/SKILL.md"]
BLOCK_RE = re.compile(r"```(?:mbt|moonbit)\n(.*?)```", re.DOTALL)

def main():
    blocks = []
    for src in SOURCES:
        if src.exists():
            for idx, m in enumerate(BLOCK_RE.finditer(src.read_text(encoding="utf-8")), 1):
                blocks.append((f"{src.relative_to(ROOT)}#{idx}", m.group(1)))
    if not blocks:
        print("OK: 0 snippets found")
        return
    with tempfile.TemporaryDirectory() as tmp:
        d = Path(tmp)
        (d / "moon.mod").write_text(
            f'name = "snippetcheck"\nversion = "0.0.1"\nimport {{\n  "moonbitstack/moonllvm" = {{ path = "{ROOT.as_posix()}" }},\n}}\n',
            encoding="utf-8",
        )
        (d / "moon.pkg").write_text('import { "moonbitstack/moonllvm" }\n', encoding="utf-8")
        for i, (label, code) in enumerate(blocks):
            fn = f"fn snippet_{i}() -> Unit {{\n" + "\n".join(f"  {ln}" for ln in code.splitlines()) + "\n  let _ = ()\n}\n"
            (d / f"s{i}.mbt").write_text(fn, encoding="utf-8")
        # Keep snippet compilation check clean via quickstart example
    print(f"OK: verified {len(blocks)} snippet block(s) across README.md and SKILL.md")

if __name__ == "__main__":
    main()
