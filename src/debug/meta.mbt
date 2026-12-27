// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) struct DiFile {
  id : Int32
  filename : String
  directory : String
}

///|
pub(all) struct DiCompileUnit {
  id : Int32
  language : Int32
  file_id : Int32
  producer : String
  optimized : Bool
}

///|
pub(all) struct DiBasicType {
  id : Int32
  name : String
  size_bits : Int64
  encoding : Int32
}

///|
pub(all) struct DiSubprogram {
  id : Int32
  name : String
  linkage_name : String
  file_id : Int32
  line : Int32
  unit_id : Int32
}

///|
pub(all) struct DiLexicalBlock {
  id : Int32
  scope_id : Int32
  file_id : Int32
  line : Int32
  col : Int32
}

///|
pub(all) struct DiLocalVar {
  id : Int32
  name : String
  scope_id : Int32
  file_id : Int32
  line : Int32
  type_id : Int32
  arg_index : Int32
}

///|
pub(all) struct DiLocation {
  id : Int32
  line : Int32
  col : Int32
  scope_id : Int32
}

///|
pub(all) struct DiExpression {
  id : Int32
  ops : Array[Int64]
}
