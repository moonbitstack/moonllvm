// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) enum ComdatKind {
  Any
  ExactMatch
  Largest
  NoDeduplicate
  SameSize
}

///|
pub fn ComdatKind::to_ll(self : ComdatKind) -> String {
  match self {
    Any => "any"
    ExactMatch => "exactmatch"
    Largest => "largest"
    NoDeduplicate => "nodeduplicate"
    SameSize => "samesize"
  }
}

///|
pub(all) struct Comdat {
  name : String
  kind : ComdatKind
}

///|
pub(all) struct Global {
  name : String
  value_ty : LlvmType
  addrspace : Int32
  linkage : Linkage
  visibility : Visibility
  dll_storage : DllStorage
  thread_local : ThreadLocal
  is_constant : Bool
  unnamed_addr : Bool
  align : Int32
  section : String
  comdat : String
  init : Const?
  attrs : AttrSet
}

///|
pub fn Global::new(
  name : String,
  value_ty : LlvmType,
  init~ : Const? = None,
  is_constant~ : Bool = false,
  linkage~ : Linkage = External,
  addrspace~ : Int32 = 0,
  align~ : Int32 = 0,
) -> Global {
  {
    name,
    value_ty,
    addrspace,
    linkage,
    visibility: Default,
    dll_storage: None,
    thread_local: NotThreadLocal,
    is_constant,
    unnamed_addr: false,
    align,
    section: "",
    comdat: "",
    init,
    attrs: AttrSet::empty(),
  }
}

///|
pub(all) struct Alias {
  name : String
  value_ty : LlvmType
  linkage : Linkage
  aliasee : Const
}

///|
pub(all) struct IFunc {
  name : String
  value_ty : LlvmType
  linkage : Linkage
  resolver : String
}

///|
pub(all) struct InlineAsm {
  asm_text : String
  constraints : String
  side_effects : Bool
  align_stack : Bool
}

///|
pub(all) struct OperandBundle {
  tag : String
  args : Array[Operand]
}

///|
pub(all) enum MetaVal {
  Str(String)
  NodeRef(Int32)
  TypeVal(LlvmType, Const)
  Empty
}

///|
pub(all) struct MetaNode {
  id : Int32
  distinct : Bool
  tag : String
  items : Array[MetaVal]
}

///|
pub(all) struct NamedMeta {
  name : String
  nodes : Array[Int32]
}

///|
pub(all) struct AttrGroup {
  id : Int32
  attrs : AttrSet
}
