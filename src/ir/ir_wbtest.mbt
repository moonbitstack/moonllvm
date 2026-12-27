// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "types format and interning" {
  let tbl = TypeTable::new()
  let st = tbl.define_struct("Point", [i32_ty(), Double])
  assert_eq(st.to_ll(), "%Point")
  let id1 = tbl.intern(Ptr(0))
  let id2 = tbl.intern(ptr_ty())
  assert_eq(id1, id2)
  assert_eq(ScalableVector(4, i32_ty()).to_ll(), "<vscale x 4 x i32>")
  assert_eq(Ptr(3).to_ll(), "ptr addrspace(3)")
  assert_eq(
    Func(i64_ty(), [i32_ty(), ptr_ty()], true).to_ll(),
    "i64 (i32, ptr, ...)",
  )
}

///|
test "fp bit pattern hex preservation" {
  let neg_zero = FpVal::from_f64(-0.0)
  assert_eq(neg_zero.to_ll_hex(), "0x8000000000000000")
  let qnan = FpVal::from_bits(Double, 0x7FF8000000000042UL)
  assert_eq(qnan.to_ll_hex(), "0x7FF8000000000042")
  let f16_one = FpVal::from_bits(Half, 0x3C00UL)
  assert_eq(f16_one.to_ll_hex(), "0xH3C00")
}

///|
test "intrinsic overloading names" {
  assert_eq(intrinsic_name(CtPop, [i64_ty()]), "llvm.ctpop.i64")
  assert_eq(
    intrinsic_name(VectorReduceAdd, [Vector(4, i32_ty())]),
    "llvm.vector.reduce.add.v4i32",
  )
  assert_eq(intrinsic_name(Trap, []), "llvm.trap")
}

///|
test "atomic ordering lattice and flags" {
  assert_true(AtomicOrder::SeqCst.rank() > AtomicOrder::AcqRel.rank())
  assert_true(AtomicOrder::Monotonic.rank() > AtomicOrder::NotAtomic.rank())
  assert_eq(FastMath::fast().to_ll(), "fast")
  assert_eq(IntFlags::{ nsw: true, nuw: false, exact: false, }.to_ll(), "nsw")
}
