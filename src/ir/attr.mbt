// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) enum CallConv {
  C
  Fast
  Cold
  Tail
  Swift
  PreserveMost
  PreserveAll
  X86VectorCall
  SpirKernel
  PtxKernel
  Custom(Int32)
}

///|
pub impl Eq for CallConv with fn equal(self, other) {
  match (self, other) {
    (C, C) => true
    (Fast, Fast) => true
    (Cold, Cold) => true
    (Tail, Tail) => true
    (Swift, Swift) => true
    (PreserveMost, PreserveMost) => true
    (PreserveAll, PreserveAll) => true
    (X86VectorCall, X86VectorCall) => true
    (SpirKernel, SpirKernel) => true
    (PtxKernel, PtxKernel) => true
    (Custom(a), Custom(b)) => a == b
    _ => false
  }
}

///|
pub fn CallConv::to_ll(self : CallConv) -> String {
  match self {
    C => ""
    Fast => "fastcc"
    Cold => "coldcc"
    Tail => "tailcc"
    Swift => "swiftcc"
    PreserveMost => "preserve_mostcc"
    PreserveAll => "preserve_allcc"
    X86VectorCall => "x86_vectorcallcc"
    SpirKernel => "spir_kernel"
    PtxKernel => "ptx_kernel"
    Custom(n) => "cc \{n}"
  }
}

///|
pub(all) enum Linkage {
  External
  Private
  Internal
  LinkOnce
  LinkOnceOdr
  Weak
  WeakOdr
  Common
  Appending
  ExternWeak
  AvailableExternally
}

///|
pub impl Eq for Linkage with fn equal(self, other) {
  self.to_ll() == other.to_ll()
}

///|
pub fn Linkage::to_ll(self : Linkage) -> String {
  match self {
    External => ""
    Private => "private"
    Internal => "internal"
    LinkOnce => "linkonce"
    LinkOnceOdr => "linkonce_odr"
    Weak => "weak"
    WeakOdr => "weak_odr"
    Common => "common"
    Appending => "appending"
    ExternWeak => "extern_weak"
    AvailableExternally => "available_externally"
  }
}

///|
pub(all) enum Visibility {
  Default
  Hidden
  Protected
}

///|
pub fn Visibility::to_ll(self : Visibility) -> String {
  match self {
    Default => ""
    Hidden => "hidden"
    Protected => "protected"
  }
}

///|
pub(all) enum DllStorage {
  None
  Import
  Export
}

///|
pub fn DllStorage::to_ll(self : DllStorage) -> String {
  match self {
    None => ""
    Import => "dllimport"
    Export => "dllexport"
  }
}

///|
pub(all) enum ThreadLocal {
  NotThreadLocal
  GeneralDynamic
  LocalDynamic
  InitialExec
  LocalExec
}

///|
pub fn ThreadLocal::to_ll(self : ThreadLocal) -> String {
  match self {
    NotThreadLocal => ""
    GeneralDynamic => "thread_local"
    LocalDynamic => "thread_local(localdynamic)"
    InitialExec => "thread_local(initialexec)"
    LocalExec => "thread_local(localexec)"
  }
}

///|
pub(all) enum Attr {
  AlwaysInline
  NoInline
  OptNone
  OptSize
  MinSize
  NoUnwind
  ReadNone
  ReadOnly
  WriteOnly
  NoReturn
  NoAlias
  NonNull
  NoCapture
  SignExt
  ZeroExt
  InReg
  ByVal(LlvmType)
  SRet(LlvmType)
  Align(Int32)
  Dereferenceable(Int64)
  NoUndef
  Cold
  Hot
  Memory(String)
  StringAttr(String, String)
  CustomAttr(String)
}

///|
pub fn Attr::to_ll(self : Attr) -> String {
  match self {
    AlwaysInline => "alwaysinline"
    NoInline => "noinline"
    OptNone => "optnone"
    OptSize => "optsize"
    MinSize => "minsize"
    NoUnwind => "nounwind"
    ReadNone => "readnone"
    ReadOnly => "readonly"
    WriteOnly => "writeonly"
    NoReturn => "noreturn"
    NoAlias => "noalias"
    NonNull => "nonnull"
    NoCapture => "nocapture"
    SignExt => "signext"
    ZeroExt => "zeroext"
    InReg => "inreg"
    ByVal(t) => "byval(\{t.to_ll()})"
    SRet(t) => "sret(\{t.to_ll()})"
    Align(n) => "align \{n}"
    Dereferenceable(n) => "dereferenceable(\{n})"
    NoUndef => "noundef"
    Cold => "cold"
    Hot => "hot"
    Memory(s) => "memory(\{s})"
    StringAttr(k, "") => "\"\{k}\""
    StringAttr(k, v) => "\"\{k}\"=\"\{v}\""
    CustomAttr(s) => s
  }
}

///|
pub(all) struct AttrSet {
  attrs : Array[Attr]
}

///|
pub fn AttrSet::empty() -> AttrSet {
  { attrs: [], }
}

///|
pub fn AttrSet::of(attrs : Array[Attr]) -> AttrSet {
  { attrs, }
}

///|
pub fn AttrSet::push(self : AttrSet, attr : Attr) -> Unit {
  self.attrs.push(attr)
}

///|
pub fn AttrSet::is_empty(self : AttrSet) -> Bool {
  self.attrs.is_empty()
}

///|
pub fn AttrSet::to_ll(self : AttrSet) -> String {
  self.attrs.map(fn(a) { a.to_ll() }).join(" ")
}
