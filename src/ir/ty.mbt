// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Full modern LLVM 21 type system using opaque pointers (`Ptr(addrspace)`).
pub(all) enum LlvmType {
  Void
  Int(Int32)
  Half
  BFloat
  Float
  Double
  Fp128
  X86Fp80
  Ptr(Int32)
  Vector(Int32, LlvmType)
  ScalableVector(Int32, LlvmType)
  Array(Int64, LlvmType)
  Struct(Array[LlvmType], Bool)
  NamedStruct(String)
  Func(LlvmType, Array[LlvmType], Bool)
  Label
  Token
  Metadata
  TargetExt(String)
}

///|
/// Opaque default address-space pointer `ptr`.
pub fn ptr_ty(addrspace~ : Int32 = 0) -> LlvmType {
  Ptr(addrspace)
}

///|
/// Convenience integer type constructor clamped to LLVM valid range `[1, 8388608]`.
pub fn int_ty(bits : Int32) -> LlvmType {
  let b = if bits < 1 { 1 } else if bits > 8388608 { 8388608 } else { bits }
  Int(b)
}

///|
pub fn i1_ty() -> LlvmType {
  Int(1)
}

///|
pub fn i8_ty() -> LlvmType {
  Int(8)
}

///|
pub fn i16_ty() -> LlvmType {
  Int(16)
}

///|
pub fn i32_ty() -> LlvmType {
  Int(32)
}

///|
pub fn i64_ty() -> LlvmType {
  Int(64)
}

///|
pub fn i128_ty() -> LlvmType {
  Int(128)
}

///|
pub fn LlvmType::is_int(self : LlvmType) -> Bool {
  match self {
    Int(_) => true
    _ => false
  }
}

///|
pub fn LlvmType::is_float(self : LlvmType) -> Bool {
  match self {
    Half | BFloat | Float | Double | Fp128 | X86Fp80 => true
    _ => false
  }
}

///|
pub fn LlvmType::is_ptr(self : LlvmType) -> Bool {
  match self {
    Ptr(_) => true
    _ => false
  }
}

///|
pub fn LlvmType::is_vector(self : LlvmType) -> Bool {
  match self {
    Vector(_, _) | ScalableVector(_, _) => true
    _ => false
  }
}

///|
pub fn LlvmType::is_aggregate(self : LlvmType) -> Bool {
  match self {
    Array(_, _) | Struct(_, _) | NamedStruct(_) => true
    _ => false
  }
}

///|
pub fn LlvmType::is_first_class(self : LlvmType) -> Bool {
  match self {
    Void | Func(_, _, _) => false
    _ => true
  }
}

///|
pub fn LlvmType::is_sized(self : LlvmType) -> Bool {
  match self {
    Void | Label | Token | Metadata | Func(_, _, _) | NamedStruct(_) => false
    _ => true
  }
}

///|
pub fn LlvmType::bit_width(self : LlvmType) -> Int32 {
  match self {
    Int(n) => n
    Half | BFloat => 16
    Float => 32
    Double => 64
    X86Fp80 => 80
    Fp128 => 128
    _ => 0
  }
}

///|
pub fn LlvmType::equal(self : LlvmType, other : LlvmType) -> Bool {
  match (self, other) {
    (Void, Void) => true
    (Int(a), Int(b)) => a == b
    (Half, Half) => true
    (BFloat, BFloat) => true
    (Float, Float) => true
    (Double, Double) => true
    (Fp128, Fp128) => true
    (X86Fp80, X86Fp80) => true
    (Ptr(a), Ptr(b)) => a == b
    (Vector(n1, t1), Vector(n2, t2)) => n1 == n2 && t1.equal(t2)
    (ScalableVector(n1, t1), ScalableVector(n2, t2)) => n1 == n2 && t1.equal(t2)
    (Array(n1, t1), Array(n2, t2)) => n1 == n2 && t1.equal(t2)
    (Struct(f1, p1), Struct(f2, p2)) =>
      if p1 != p2 || f1.length() != f2.length() {
        false
      } else {
        for i in 0..<f1.length() {
          if !f1[i].equal(f2[i]) {
            return false
          }
        }
        true
      }
    (NamedStruct(a), NamedStruct(b)) => a == b
    (Func(r1, p1, v1), Func(r2, p2, v2)) =>
      if v1 != v2 || !r1.equal(r2) || p1.length() != p2.length() {
        false
      } else {
        for i in 0..<p1.length() {
          if !p1[i].equal(p2[i]) {
            return false
          }
        }
        true
      }
    (Label, Label) => true
    (Token, Token) => true
    (Metadata, Metadata) => true
    (TargetExt(a), TargetExt(b)) => a == b
    _ => false
  }
}

///|
pub impl Eq for LlvmType with fn equal(self, other) {
  self.equal(other)
}

///|
pub fn LlvmType::to_ll(self : LlvmType) -> String {
  match self {
    Void => "void"
    Int(n) => "i\{n}"
    Half => "half"
    BFloat => "bfloat"
    Float => "float"
    Double => "double"
    Fp128 => "fp128"
    X86Fp80 => "x86_fp80"
    Ptr(0) => "ptr"
    Ptr(n) => "ptr addrspace(\{n})"
    Vector(n, t) => "<\{n} x \{t.to_ll()}>"
    ScalableVector(n, t) => "<vscale x \{n} x \{t.to_ll()}>"
    Array(n, t) => "[\{n} x \{t.to_ll()}]"
    Struct(fields, packed) => {
      let buf = StringBuilder()
      if packed {
        buf.write_string("<{ ")
      } else {
        buf.write_string("{ ")
      }
      for i in 0..<fields.length() {
        if i > 0 {
          buf.write_string(", ")
        }
        buf.write_string(fields[i].to_ll())
      }
      if packed {
        buf.write_string(" }>")
      } else {
        buf.write_string(" }")
      }
      buf.to_string()
    }
    NamedStruct(name) => "%\{name}"
    Func(ret, params, vararg) => {
      let buf = StringBuilder()
      buf.write_string(ret.to_ll())
      buf.write_string(" (")
      for i in 0..<params.length() {
        if i > 0 {
          buf.write_string(", ")
        }
        buf.write_string(params[i].to_ll())
      }
      if vararg {
        if params.length() > 0 {
          buf.write_string(", ")
        }
        buf.write_string("...")
      }
      buf.write_string(")")
      buf.to_string()
    }
    Label => "label"
    Token => "token"
    Metadata => "metadata"
    TargetExt(name) => "target(\"\{name}\")"
  }
}

///|
pub impl Show for LlvmType with fn output(self, logger) {
  logger.write_string(self.to_ll())
}

///|
/// Structural interning table avoiding recursive cycles for named structs.
pub struct TypeTable {
  named : Map[String, StructDef]
  interned : Array[LlvmType]
}

///|
pub(all) struct StructDef {
  name : String
  fields : Array[LlvmType]
  packed : Bool
  opaque_ : Bool
}

///|
pub fn TypeTable::new() -> TypeTable {
  { named: Map([]), interned: [], }
}

///|
pub fn TypeTable::intern(self : TypeTable, ty : LlvmType) -> Int32 {
  for i in 0..<self.interned.length() {
    if self.interned[i].equal(ty) {
      return i
    }
  }
  let id = self.interned.length()
  self.interned.push(ty)
  id
}

///|
pub fn TypeTable::define_struct(
  self : TypeTable,
  name : String,
  fields : Array[LlvmType],
  packed~ : Bool = false,
) -> LlvmType {
  self.named[name] = { name, fields, packed, opaque_: false, }
  NamedStruct(name)
}

///|
pub fn TypeTable::declare_opaque(self : TypeTable, name : String) -> LlvmType {
  self.named[name] = { name, fields: [], packed: false, opaque_: true, }
  NamedStruct(name)
}

///|
pub fn TypeTable::resolve(self : TypeTable, name : String) -> StructDef? {
  self.named.get(name)
}
