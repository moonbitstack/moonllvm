// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) struct Param {
  name : String
  ty : LlvmType
  attrs : AttrSet
}

///|
pub fn Param::new(
  ty : LlvmType,
  name~ : String = "",
  attrs~ : AttrSet = AttrSet::empty(),
) -> Param {
  { name, ty, attrs, }
}

///|
pub(all) struct Func {
  name : String
  ret_ty : LlvmType
  params : Array[Param]
  vararg : Bool
  linkage : Linkage
  visibility : Visibility
  dll_storage : DllStorage
  call_conv : CallConv
  ret_attrs : AttrSet
  fn_attrs : AttrSet
  section : String
  comdat : String
  blocks : Array[Block]
  mut next_id : Int32
}

///|
pub fn Func::new(
  name : String,
  ret_ty : LlvmType,
  params : Array[Param],
  vararg~ : Bool = false,
  linkage~ : Linkage = External,
  call_conv~ : CallConv = C,
) -> Func {
  {
    name,
    ret_ty,
    params,
    vararg,
    linkage,
    visibility: Default,
    dll_storage: None,
    call_conv,
    ret_attrs: AttrSet::empty(),
    fn_attrs: AttrSet::empty(),
    section: "",
    comdat: "",
    blocks: [],
    next_id: 0,
  }
}

///|
pub fn Func::is_declaration(self : Func) -> Bool {
  self.blocks.is_empty()
}

///|
pub fn Func::sig(self : Func) -> LlvmType {
  Func(self.ret_ty, self.params.map(fn(p) { p.ty }), self.vararg)
}

///|
pub fn Func::fresh_id(self : Func) -> ValueId {
  let id = self.next_id
  self.next_id = id + 1
  ValueId::new(id)
}

///|
pub fn Func::add_block(self : Func, label : String) -> Block {
  let b = Block::new(label)
  self.blocks.push(b)
  b
}

///|
pub fn Func::get_block(self : Func, label : String) -> Block? {
  for b in self.blocks {
    if b.label == label {
      return Some(b)
    }
  }
  None
}

///|
pub fn Func::iter(self : Func) -> Iter[Block] {
  self.blocks.iter()
}

///|
#alias("_[_]")
pub fn Func::at(self : Func, label : String) -> Block? {
  self.get_block(label)
}

///|
pub(all) struct Module {
  name : String
  mut source_filename : String
  mut datalayout : String
  mut target_triple : String
  types : TypeTable
  comdats : Array[Comdat]
  globals : Array[Global]
  aliases : Array[Alias]
  ifuncs : Array[IFunc]
  funcs : Array[Func]
  attr_groups : Array[AttrGroup]
  meta_nodes : Array[MetaNode]
  named_meta : Array[NamedMeta]
  mut module_asm : String
}

///|
pub fn Module::new(
  name : String,
  datalayout~ : String = "",
  target_triple~ : String = "",
) -> Module {
  {
    name,
    source_filename: name,
    datalayout,
    target_triple,
    types: TypeTable::new(),
    comdats: [],
    globals: [],
    aliases: [],
    ifuncs: [],
    funcs: [],
    attr_groups: [],
    meta_nodes: [],
    named_meta: [],
    module_asm: "",
  }
}

///|
pub fn Module::add_global(self : Module, g : Global) -> Unit {
  self.globals.push(g)
}

///|
pub fn Module::get_global(self : Module, name : String) -> Global? {
  for g in self.globals {
    if g.name == name {
      return Some(g)
    }
  }
  None
}

///|
pub fn Module::add_func(self : Module, f : Func) -> Unit {
  self.funcs.push(f)
}

///|
pub fn Module::get_func(self : Module, name : String) -> Func? {
  for f in self.funcs {
    if f.name == name {
      return Some(f)
    }
  }
  None
}

///|
pub fn Module::add_meta(
  self : Module,
  items : Array[MetaVal],
  distinct~ : Bool = false,
  tag~ : String = "",
) -> Int32 {
  let id = self.meta_nodes.length()
  self.meta_nodes.push({ id, distinct, tag, items, })
  id
}

///|
pub fn Module::add_named_meta(
  self : Module,
  name : String,
  node_id : Int32,
) -> Unit {
  for nm in self.named_meta {
    if nm.name == name {
      nm.nodes.push(node_id)
      return
    }
  }
  self.named_meta.push({ name, nodes: [node_id], })
}

///|
pub fn Module::add_attr_group(self : Module, attrs : AttrSet) -> Int32 {
  let id = self.attr_groups.length()
  self.attr_groups.push({ id, attrs, })
  id
}

///|
pub fn Module::iter(self : Module) -> Iter[Func] {
  self.funcs.iter()
}

///|
#alias("_[_]")
pub fn Module::at(self : Module, name : String) -> Func? {
  self.get_func(name)
}
