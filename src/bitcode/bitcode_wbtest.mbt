// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "vbr and char6 roundtrip" {
  let w = BitWriter::new()
  let samples : Array[UInt64] = [0UL, 1UL, 31UL, 32UL, 1023UL, 999999UL]
  for s in samples {
    w.write_vbr(s, 6)
  }
  let c = BitCursor::from_bytes(w.to_bytes())
  for s in samples {
    assert_eq(c.read_vbr(6), s)
  }
  assert_eq(char6_decode(char6_encode('z')), 'z')
  assert_eq(char6_decode(char6_encode('.')), '.')
  assert_eq(char6_decode(char6_encode('_')), '_')
}

///|
test "bitcode module write and parse roundtrip" {
  let m = @ir.Module::new(
    "bc_mod",
    datalayout="e-m:e-p:64:64-i64:64",
    target_triple="x86_64-unknown-linux-gnu",
  )
  m.add_func(@ir.Func::new("main", @ir.i32_ty(), []))
  let bytes = write_bc(m)
  assert_eq(bytes[0], b'B')
  assert_eq(bytes[1], b'C')
  assert_eq(bytes[2], b'\xC0')
  assert_eq(bytes[3], b'\xDE')
  let decoded = parse_bc(bytes)
  assert_eq(decoded.source_filename, "bc_mod")
  assert_eq(decoded.datalayout, "e-m:e-p:64:64-i64:64")
  assert_eq(decoded.target_triple, "x86_64-unknown-linux-gnu")
  assert_eq(decoded.funcs.length(), 1)
  assert_eq(decoded.funcs[0].name, "main")
}

///|
test "invalid bitcode magic refused" {
  let res = try {
    let _ = parse_bc(b"NOPE")
    false
  } catch {
    Refused(_) => true
    _ => false
  }
  assert_true(res)
}
