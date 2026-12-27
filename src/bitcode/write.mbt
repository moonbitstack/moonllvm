// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Module block record codes matching LLVM Bitcode Format.
let mod_code_version : Int32 = 1

///|
let mod_code_triple : Int32 = 2

///|
let mod_code_datalayout : Int32 = 3

///|
let mod_code_source_filename : Int32 = 16

///|
let mod_code_function : Int32 = 8

///|
/// Type block record codes (`TYPE_BLOCK_ID_NEW`).
let type_code_numentry : Int32 = 1

///|
let type_code_void : Int32 = 2

///|
let type_code_float : Int32 = 3

///|
let type_code_double : Int32 = 4

///|
let type_code_label : Int32 = 5

///|
let type_code_opaque : Int32 = 6

///|
let type_code_integer : Int32 = 7

///|
let type_code_half : Int32 = 10

///|
let type_code_bfloat : Int32 = 23

///|
let type_code_fp128 : Int32 = 13

///|
let type_code_x86_fp80 : Int32 = 12

///|
let type_code_ptr : Int32 = 25

///|
/// Encode a single LLVM type into the `TYPE_BLOCK_ID_NEW` subblock.
fn write_type_entry(w : BitWriter, ty : @ir.LlvmType) -> Unit {
  match ty {
    @ir.Void => w.emit_unabbrev(type_code_void, [], abbrev_len=4)
    @ir.Float => w.emit_unabbrev(type_code_float, [], abbrev_len=4)
    @ir.Double => w.emit_unabbrev(type_code_double, [], abbrev_len=4)
    @ir.Half => w.emit_unabbrev(type_code_half, [], abbrev_len=4)
    @ir.BFloat => w.emit_unabbrev(type_code_bfloat, [], abbrev_len=4)
    @ir.Fp128 => w.emit_unabbrev(type_code_fp128, [], abbrev_len=4)
    @ir.X86Fp80 => w.emit_unabbrev(type_code_x86_fp80, [], abbrev_len=4)
    @ir.Label => w.emit_unabbrev(type_code_label, [], abbrev_len=4)
    @ir.Int(bits) =>
      w.emit_unabbrev(type_code_integer, [bits.to_uint64()], abbrev_len=4)
    @ir.Ptr(asp) =>
      w.emit_unabbrev(type_code_ptr, [asp.to_uint64()], abbrev_len=4)
    _ => w.emit_unabbrev(type_code_opaque, [], abbrev_len=4)
  }
}

///|
/// Write an `@ir.Module` into pure LLVM Bitcode `.bc` binary bytes.
pub fn write_bc(m : @ir.Module) -> Bytes {
  let w = BitWriter::new()
  w.emit_magic()
  let mod_patch = w.enter_subblock(block_module, 4)
  w.emit_unabbrev(mod_code_version, [2UL], abbrev_len=4)
  if !m.target_triple.is_empty() {
    w.emit_str_record(mod_code_triple, m.target_triple, abbrev_len=4)
  }
  if !m.datalayout.is_empty() {
    w.emit_str_record(mod_code_datalayout, m.datalayout, abbrev_len=4)
  }
  if !m.source_filename.is_empty() {
    w.emit_str_record(mod_code_source_filename, m.source_filename, abbrev_len=4)
  }
  // Type block
  let ty_list : Array[@ir.LlvmType] = [
    @ir.Void,
    @ir.i32_ty(),
    @ir.i64_ty(),
    @ir.ptr_ty(),
  ]
  for f in m.funcs {
    ty_list.push(f.ret_ty)
    for p in f.params {
      ty_list.push(p.ty)
    }
  }
  let ty_patch = w.enter_subblock(block_type_new, 4, parent_abbrev_len=4)
  w.emit_unabbrev(
    type_code_numentry,
    [ty_list.length().to_uint64()],
    abbrev_len=4,
  )
  for ty in ty_list {
    write_type_entry(w, ty)
  }
  w.end_block(ty_patch, 4)
  // Emit function declarations/entries referencing type indices
  for f in m.funcs {
    let is_proto = if f.is_declaration() { 1UL } else { 0UL }
    w.emit_unabbrev(mod_code_function, [0UL, 0UL, is_proto], abbrev_len=4)
  }
  // Value symbol table (records function names)
  let sym_patch = w.enter_subblock(block_value_symtab, 4, parent_abbrev_len=4)
  for i in 0..<m.funcs.length() {
    let ops : Array[UInt64] = [i.to_uint64()]
    let name = m.funcs[i].name
    for j in 0..<name.length() {
      ops.push(name.get_char(j).unwrap().to_int().to_uint64())
    }
    w.emit_unabbrev(1, ops, abbrev_len=4)
  }
  w.end_block(sym_patch, 4)
  w.end_block(mod_patch, 4)
  w.align_32()
  w.to_bytes()
}
