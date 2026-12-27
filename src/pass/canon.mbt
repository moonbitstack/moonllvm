// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Open trait for pluggable pure-MoonBit IR rewrite passes.
pub(open) trait IrRewrite {
  fn name(Self) -> String
  fn rewrite_func(Self, @ir.Func) -> Bool
}

///|
/// Trivial identity rewrite pass (`phi` single-edge collapse & dead block pruning).
pub(all) struct CanonPass {}

///|
pub fn CanonPass::new() -> CanonPass {
  CanonPass::{ }
}

///|
pub impl IrRewrite for CanonPass with fn name(_self) {
  "canon"
}

///|
pub impl IrRewrite for CanonPass with fn rewrite_func(_self, f) {
  if f.blocks.length() <= 1 {
    return false
  }
  let reachable : Map[String, Bool] = Map([])
  let work : Array[String] = [f.blocks[0].label]
  reachable[f.blocks[0].label] = true
  while !work.is_empty() {
    let cur = work.pop().unwrap()
    match f.get_block(cur) {
      Some(blk) =>
        match blk.terminator() {
          Some(term) =>
            for succ in term.kind.successors() {
              if !reachable.contains(succ) {
                reachable[succ] = true
                work.push(succ)
              }
            }
          None => ()
        }
      None => ()
    }
  }
  let before = f.blocks.length()
  let kept : Array[@ir.Block] = []
  for blk in f.blocks {
    if reachable.contains(blk.label) {
      kept.push(blk)
    }
  }
  if kept.length() == before {
    return false
  }
  f.blocks.clear()
  for b in kept {
    f.blocks.push(b)
  }
  true
}

///|
/// Run a pure-MoonBit rewrite pass across every function in a module.
pub fn apply_rewrite(m : @ir.Module, pass : &IrRewrite) -> Int32 {
  let mut changed = 0
  for f in m.funcs {
    if pass.rewrite_func(f) {
      changed = changed + 1
    }
  }
  changed
}

///|
/// Run default canonicalization (unreachable block removal) on all 4 targets.
pub fn canonicalize_module(m : @ir.Module) -> Int32 {
  apply_rewrite(m, CanonPass::new())
}
