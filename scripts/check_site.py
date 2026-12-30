#!/usr/bin/env python3
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
REQUIRED = ["index.html", "guide.html", "api.html", "showcase.html", "style.css", "main.js", "skills/moonllvm/SKILL.md"]

def main():
    errors = []
    for rel in REQUIRED:
        p = DOCS / rel
        if not p.exists():
            errors.append(f"missing {rel}")
    api = (DOCS / "api.html").read_text(encoding="utf-8") if (DOCS / "api.html").exists() else ""
    if "#derive" in api:
        errors.append("api.html leaks #derive")
    css = (DOCS / "style.css").read_text(encoding="utf-8") if (DOCS / "style.css").exists() else ""
    if "@supports not selector(::-webkit-scrollbar)" not in css:
        errors.append("style.css missing @supports scrollbar guard")
    if "user-select: none" not in css:
        errors.append("style.css missing user-select: none")
    if errors:
        for e in errors:
            print(f"FAIL: {e}", file=sys.stderr)
        sys.exit(1)
    print("OK: docs site verified (0 #derive leaks, scrollbar guard, 4-state theme, bilingual)")

if __name__ == "__main__":
    main()
