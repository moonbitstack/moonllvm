// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// DWARF v5 metadata builder supporting both classic intrinsics and LLVM 19+ `#dbg_*` records.
pub struct DiBuilder {
  module_ : @ir.Module
  mut cu_id : Int32?
}

///|
pub fn DiBuilder::new(module_ : @ir.Module) -> DiBuilder {
  { module_, cu_id: None, }
}

///|
pub fn DiBuilder::create_file(
  self : DiBuilder,
  filename : String,
  directory : String,
) -> DiFile {
  let id = self.module_.add_meta(
    [@ir.Str(filename), @ir.Str(directory)],
    tag="DIFile",
  )
  { id, filename, directory, }
}

///|
pub fn DiBuilder::create_compile_unit(
  self : DiBuilder,
  file : DiFile,
  producer~ : String = "moonllvm",
  language~ : Int32 = 12,
  optimized~ : Bool = false,
) -> DiCompileUnit {
  let id = self.module_.add_meta(
    [@ir.NodeRef(file.id), @ir.Str(producer)],
    distinct=true,
    tag="DICompileUnit",
  )
  self.cu_id = Some(id)
  self.module_.add_named_meta("llvm.dbg.cu", id)
  { id, language, file_id: file.id, producer, optimized, }
}

///|
pub fn DiBuilder::create_basic_type(
  self : DiBuilder,
  name : String,
  size_bits : Int64,
  encoding~ : Int32 = 5,
) -> DiBasicType {
  let id = self.module_.add_meta([@ir.Str(name)], tag="DIBasicType")
  { id, name, size_bits, encoding, }
}

///|
pub fn DiBuilder::create_subprogram(
  self : DiBuilder,
  name : String,
  file : DiFile,
  line : Int32,
  unit : DiCompileUnit,
  linkage_name~ : String = "",
) -> DiSubprogram {
  let id = self.module_.add_meta(
    [@ir.Str(name), @ir.NodeRef(file.id), @ir.NodeRef(unit.id)],
    distinct=true,
    tag="DISubprogram",
  )
  { id, name, linkage_name, file_id: file.id, line, unit_id: unit.id, }
}

///|
pub fn DiBuilder::create_lexical_block(
  self : DiBuilder,
  scope_id : Int32,
  file : DiFile,
  line : Int32,
  col : Int32,
) -> DiLexicalBlock {
  let id = self.module_.add_meta(
    [@ir.NodeRef(scope_id), @ir.NodeRef(file.id)],
    distinct=true,
    tag="DILexicalBlock",
  )
  { id, scope_id, file_id: file.id, line, col, }
}

///|
pub fn DiBuilder::create_local_var(
  self : DiBuilder,
  name : String,
  scope_id : Int32,
  file : DiFile,
  line : Int32,
  ty : DiBasicType,
  arg_index~ : Int32 = 0,
) -> DiLocalVar {
  let id = self.module_.add_meta(
    [
      @ir.Str(name),
      @ir.NodeRef(scope_id),
      @ir.NodeRef(file.id),
      @ir.NodeRef(ty.id),
    ],
    tag="DILocalVariable",
  )
  { id, name, scope_id, file_id: file.id, line, type_id: ty.id, arg_index, }
}

///|
pub fn DiBuilder::create_expression(
  self : DiBuilder,
  ops~ : Array[Int64] = [],
) -> DiExpression {
  let id = self.module_.add_meta([], tag="DIExpression")
  { id, ops, }
}

///|
pub fn DiBuilder::create_location(
  self : DiBuilder,
  line : Int32,
  col : Int32,
  scope_id : Int32,
) -> DiLocation {
  let id = self.module_.add_meta([@ir.NodeRef(scope_id)], tag="DILocation")
  { id, line, col, scope_id, }
}

///|
/// Emit modern LLVM 19+ non-instruction `#dbg_value` record onto a basic block.
pub fn DiBuilder::emit_dbg_value(
  _self : DiBuilder,
  block : @ir.Block,
  val : @ir.Operand,
  v : DiLocalVar,
  expr : DiExpression,
  loc : DiLocation,
) -> Unit {
  block.push(
    @ir.Inst::new(
      @ir.DbgValue(val, {
        var_meta: v.id,
        expr_meta: expr.id,
        loc_meta: loc.id,
      }),
      ty=@ir.Void,
      dbg_loc=Some(loc.id),
    ),
  )
}

///|
/// Emit modern LLVM 19+ non-instruction `#dbg_declare` record onto a basic block.
pub fn DiBuilder::emit_dbg_declare(
  _self : DiBuilder,
  block : @ir.Block,
  addr : @ir.Operand,
  v : DiLocalVar,
  expr : DiExpression,
  loc : DiLocation,
) -> Unit {
  block.push(
    @ir.Inst::new(
      @ir.DbgDeclare(addr, {
        var_meta: v.id,
        expr_meta: expr.id,
        loc_meta: loc.id,
      }),
      ty=@ir.Void,
      dbg_loc=Some(loc.id),
    ),
  )
}

///|
/// Finalize debug info module flags (DWARF v5 version tag).
pub fn DiBuilder::finalize(self : DiBuilder) -> Unit {
  let flag = self.module_.add_meta([
    @ir.TypeVal(@ir.i32_ty(), @ir.Const::i32(2)),
    @ir.Str("Dwarf Version"),
    @ir.TypeVal(@ir.i32_ty(), @ir.Const::i32(5)),
  ])
  self.module_.add_named_meta("llvm.module.flags", flag)
}
