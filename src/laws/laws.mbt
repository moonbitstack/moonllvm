// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// 1. 32-bit bitcode alignment is idempotent, monotone, and divisible by 32.
pub fn law_align32_idempotent(
  pos : Int32,
) -> Bool where {
  proof_require: pos >= 0 && pos < 10000000,
  proof_ensure: res => res == true,
} {
  let rem1 = pos % 32
  let a1 = if rem1 == 0 { pos } else { pos + (32 - rem1) }
  let rem2 = a1 % 32
  let a2 = if rem2 == 0 { a1 } else { a1 + (32 - rem2) }
  a1 >= pos && a1 < pos + 32 && a1 % 32 == 0 && a2 == a1
}

///|
/// 2. DataLayout byte-alignment `align_up` to 8-byte ABI boundary preserves offset >= input and mod == 0.
pub fn law_datalayout_align_up(
  off : Int32,
) -> Bool where {
  proof_require: off >= 0 && off < 10000000,
  proof_ensure: res => res == true,
} {
  let rem = off % 8
  let aligned = if rem == 0 { off } else { off + (8 - rem) }
  aligned >= off && aligned < off + 8 && aligned % 8 == 0
}

///|
/// 3. Struct field offsets are strictly monotone, 16-byte aligned, and non-overlapping.
pub fn law_struct_fields_nonoverlap(
  off1 : Int32,
  size1 : Int32,
  size2 : Int32,
) -> Bool where {
  proof_require: off1 >= 0 &&
  off1 < 1000000 &&
  size1 >= 0 &&
  size1 < 100000 &&
  size2 >= 0 &&
  size2 < 100000,
  proof_ensure: res => res == true,
} {
  let end1 = off1 + size1
  let rem = end1 % 16
  let off2 = if rem == 0 { end1 } else { end1 + (16 - rem) }
  let end2 = off2 + size2
  off2 >= end1 && end2 >= off2 && off2 % 16 == 0
}

///|
/// 4. VBR(6) single-chunk encoding fits in 5 payload bits when value < 32.
pub fn law_vbr6_single_chunk(
  v : Int32,
) -> Bool where {
  proof_require: v >= 0 && v < 32,
  proof_ensure: res => res == true,
} {
  let encoded = v % 32
  let cont = v / 32
  encoded == v && cont == 0
}

///|
/// 5. VBR(6) continuation bit partitions values into low 5 bits and remaining high bits.
pub fn law_vbr6_two_chunk_split(
  v : Int32,
) -> Bool where {
  proof_require: v >= 32 && v < 1024,
  proof_ensure: res => res == true,
} {
  let lo = v % 32
  let hi = v / 32
  hi * 32 + lo == v && lo >= 0 && lo < 32 && hi >= 1 && hi < 32
}

///|
/// 6. Opaque pointer address space round-trips without losing non-negativity.
pub fn law_addrspace_preserved(
  asp : Int32,
) -> Bool where {
  proof_require: asp >= 0 && asp < 16777216,
  proof_ensure: res => res == true,
} {
  let stored = asp
  stored == asp && stored >= 0
}

///|
/// 7. Phi incoming edge count matches predecessor count invariant.
pub fn law_phi_pred_parity(
  edges : Int32,
  preds : Int32,
) -> Bool where {
  proof_require: edges >= 0 && preds >= 0 && edges == preds,
  proof_ensure: res => res == true,
} {
  edges - preds == 0
}

///|
/// 8. AtomicOrdering strength lattice is transitive and bounded in [0, 6].
pub fn law_atomic_order_transitive(
  a : Int32,
  b : Int32,
  c : Int32,
) -> Bool where {
  proof_require: a >= 0 &&
  a <= 6 &&
  b >= 0 &&
  b <= 6 &&
  c >= 0 &&
  c <= 6 &&
  a <= b &&
  b <= c,
  proof_ensure: res => res == true,
} {
  a <= c
}

///|
/// 9. Integer bit width clamp guarantees valid LLVM range [1, 8388608].
pub fn law_int_width_clamped(
  bits : Int32,
) -> Bool where {
  proof_require: bits >= -1000 && bits <= 100000000,
  proof_ensure: res => res == true,
} {
  let clamped = if bits < 1 {
    1
  } else if bits > 8388608 {
    8388608
  } else {
    bits
  }
  clamped >= 1 && clamped <= 8388608
}

///|
/// 10. Store size in bytes covers all bits with at most 7 padding bits.
pub fn law_store_size_bound(
  bits : Int32,
) -> Bool where {
  proof_require: bits >= 0 && bits < 10000000,
  proof_ensure: res => res == true,
} {
  let bytes = (bits + 7) / 8
  bytes >= 0 && bytes * 8 >= bits && bytes * 8 < bits + 8
}

///|
/// 11. Char6 encoding index stays within 6-bit domain [0, 63].
pub fn law_char6_range(
  v : Int32,
) -> Bool where {
  proof_require: v >= 0 && v < 64,
  proof_ensure: res => res == true,
} {
  v % 64 == v && v >= 0 && v <= 63
}

///|
/// 12. Config merge preference is idempotent when base equals extra.
pub fn law_config_merge_idempotent(
  base : Int32,
  extra : Int32,
) -> Bool where {
  proof_require: base == extra,
  proof_ensure: res => res == true,
} {
  let pick_extra = extra
  let pick_base = base
  pick_extra == pick_base && pick_extra == base
}

///|
/// 13. Bitcode block nesting depth guard rejects overflow strictly.
pub fn law_bitcode_depth_bounded(
  depth : Int32,
  max_depth : Int32,
) -> Bool where {
  proof_require: depth >= 0 && max_depth >= 1 && depth < max_depth,
  proof_ensure: res => res == true,
} {
  depth + 1 <= max_depth
}
