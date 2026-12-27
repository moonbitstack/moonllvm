// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "parse_ll and print_ll roundtrip" {
  let src =
    #|source_filename = "calc.ll"
    #|target datalayout = "e-m:e-p:64:64-i64:64"
    #|target triple = "x86_64-unknown-linux-gnu"
    #|
    #|define i32 @add(i32 %a, i32 %b) {
    #|entry:
    #|  %sum = add nsw i32 %a, %b
    #|  ret i32 %sum
    #|}
  let m = parse_ll(src)
  assert_eq(m.source_filename, "calc.ll")
  assert_eq(m.target_triple, "x86_64-unknown-linux-gnu")
  assert_eq(m.funcs.length(), 1)
  let printed = print_ll(m)
  assert_true(printed.contains("define i32 @add(i32 %a, i32 %b)"))
  assert_true(printed.contains("add nsw i32 %a, %b"))
  let reparsed = parse_ll(printed)
  assert_eq(reparsed.funcs.length(), 1)
  assert_eq(reparsed.funcs[0].blocks[0].insts.length(), 2)
}
