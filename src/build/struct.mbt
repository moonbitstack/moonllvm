// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub fn DataLayout::struct_offsets(
  self : DataLayout,
  fields : Array[@ir.LlvmType],
  packed : Bool,
  types~ : @ir.TypeTable = @ir.TypeTable::new(),
) -> Array[Int64] {
  let out : Array[Int64] = []
  let mut off = 0L
  for f in fields {
    if !packed {
      off = align_up(off, self.abi_align(f, types~))
    }
    out.push(off)
    off = off + self.alloc_size(f, types~)
  }
  out
}

///|
fn DataLayout::struct_total_bytes(
  self : DataLayout,
  fields : Array[@ir.LlvmType],
  packed : Bool,
  types : @ir.TypeTable,
) -> Int64 {
  let mut off = 0L
  let mut max_align = 1L
  for f in fields {
    if !packed {
      let a = self.abi_align(f, types~)
      if a > max_align {
        max_align = a
      }
      off = align_up(off, a)
    }
    off = off + self.alloc_size(f, types~)
  }
  if packed {
    off
  } else {
    align_up(off, max_align)
  }
}
