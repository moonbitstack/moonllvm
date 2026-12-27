#!/usr/bin/env python3
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

SAMPLE_LL = """\
source_filename = "conformance.ll"
target datalayout = "e-m:e-p:64:64-i64:64"
target triple = "x86_64-unknown-linux-gnu"

define i32 @add_nsw(i32 %a, i32 %b) {
entry:
  %sum = add nsw i32 %a, %b
  ret i32 %sum
}

define i64 @const_fold() {
entry:
  %p = alloca i64
  store i64 20, ptr %p
  %v = load i64, ptr %p
  %r = add i64 %v, 22
  ret i64 %r
}
"""

def main():
    for tool in ("llvm-as", "llvm-dis", "opt"):
        if not shutil.which(tool):
            print(f"FAIL: missing {tool} in PATH", file=sys.stderr)
            sys.exit(1)
    with tempfile.TemporaryDirectory() as tmp:
        d = Path(tmp)
        ll_in = d / "in.ll"
        bc = d / "out.bc"
        ll_out = d / "out.ll"
        opt_ll = d / "opt.ll"
        ll_in.write_text(SAMPLE_LL, encoding="utf-8")
        subprocess.run(["llvm-as", str(ll_in), "-o", str(bc)], check=True)
        subprocess.run(["llvm-dis", str(bc), "-o", str(ll_out)], check=True)
        subprocess.run(["opt", "-passes=verify", str(bc), "-disable-output"], check=True)
        subprocess.run(["opt", "-passes=default<O3>", "-S", str(bc), "-o", str(opt_ll)], check=True)
        dis_txt = ll_out.read_text(encoding="utf-8")
        opt_txt = opt_ll.read_text(encoding="utf-8")
        assert "define i32 @add_nsw" in dis_txt
        assert "ret i64 42" in opt_txt
        print(f"OK: llvm-as ({bc.stat().st_size}B bc), llvm-dis, opt verify, and opt default<O3> (ret i64 42) passed")

if __name__ == "__main__":
    main()
