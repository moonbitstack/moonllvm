// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Open trait for resolving host symbols inside an `ORC v2` `JITDylib`.
pub(open) trait SymbolResolver {
  fn resolve_symbol(Self, String) -> UInt64?
}

///|
/// Open trait for persisting/caching compiled JIT object bytes.
pub(open) trait ObjectMemory {
  fn get_object(Self, String) -> Bytes?
  fn put_object(Self, String, Bytes) -> Unit
}

///|
/// Default in-memory symbol table implementing `SymbolResolver`.
pub struct SymbolTable {
  entries : Map[String, UInt64]
}

///|
pub fn SymbolTable::new() -> SymbolTable {
  { entries: Map([]), }
}

///|
pub fn SymbolTable::set(
  self : SymbolTable,
  name : String,
  addr : UInt64,
) -> Unit {
  self.entries[name] = addr
}

///|
pub impl SymbolResolver for SymbolTable with fn resolve_symbol(self, name) {
  self.entries.get(name)
}

///|
/// Default in-memory object cache implementing `ObjectMemory`.
pub struct MemCache {
  objects : Map[String, Bytes]
}

///|
pub fn MemCache::new() -> MemCache {
  { objects: Map([]), }
}

///|
pub impl ObjectMemory for MemCache with fn get_object(self, key) {
  self.objects.get(key)
}

///|
pub impl ObjectMemory for MemCache with fn put_object(self, key, obj) {
  self.objects[key] = obj
}
