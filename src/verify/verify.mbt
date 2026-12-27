// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) struct VerifyDiag {
  func : String
  block : String
  message : String
}

///|
pub impl Show for VerifyDiag with fn output(self, logger) {
  logger.write_string("verify(\{self.func}:\{self.block}): \{self.message}")
}

///|
fn check_def_dominates(
  dom : DomTree,
  def_blk : Map[Int32, String],
  def_pos : Map[Int32, Int32],
  cur_blk : String,
  cur_pos : Int32,
  op : @ir.Operand,
  func : String,
  diags : Array[VerifyDiag],
) -> Unit {
  match op {
    @ir.Local(id, _) =>
      match (def_blk.get(id.id), def_pos.get(id.id)) {
        (Some(dblk), Some(dpos)) =>
          if dblk == cur_blk {
            if dpos >= cur_pos {
              diags.push({
                func,
                block: cur_blk,
                message: "SSA value %\{id.id} used before definition",
              })
            }
          } else if !dom.dominates(dblk, cur_blk) {
            diags.push({
              func,
              block: cur_blk,
              message: "definition of %\{id.id} in %\{dblk} does not dominate use in %\{cur_blk}",
            })
          }
        _ =>
          diags.push({
            func,
            block: cur_blk,
            message: "undefined SSA value %\{id.id}",
          })
      }
    _ => ()
  }
}

///|
fn collect_uses(kind : @ir.InstKind) -> Array[@ir.Operand] {
  match kind {
    @ir.Ret(Some(v)) => [v]
    @ir.CondBr(c, _, _) => [c]
    @ir.Switch(v, _, _) => [v]
    @ir.Bin(_, _, _, a, b) => [a, b]
    @ir.FNeg(_, v) => [v]
    @ir.Load(_, p, _, _, _, _) => [p]
    @ir.Store(v, p, _, _, _, _) => [v, p]
    @ir.Gep(_, b, idxs, _) => {
      let out = [b]
      for i in idxs {
        out.push(i)
      }
      out
    }
    @ir.Cast(_, v, _) => [v]
    @ir.ICmp(_, a, b) => [a, b]
    @ir.FCmp(_, _, a, b) => [a, b]
    @ir.Select(_, c, t, f) => [c, t, f]
    @ir.Freeze(v) => [v]
    @ir.Call(_, callee, args, _, _, _) => {
      let out = [callee]
      for a in args {
        out.push(a)
      }
      out
    }
    _ => []
  }
}

///|
/// Verify SSA dominance, terminator placement, phi predecessor parity, and basic type rules.
pub fn verify_func(f : @ir.Func) -> Array[VerifyDiag] {
  let diags : Array[VerifyDiag] = []
  if f.is_declaration() {
    return diags
  }
  let dom = DomTree::build(f)
  let def_blk : Map[Int32, String] = Map([])
  let def_pos : Map[Int32, Int32] = Map([])
  for blk in f.blocks {
    for i in 0..<blk.insts.length() {
      match blk.insts[i].result {
        Some(id) => {
          def_blk[id.id] = blk.label
          def_pos[id.id] = i
        }
        None => ()
      }
    }
  }
  for blk in f.blocks {
    if blk.insts.is_empty() {
      diags.push({
        func: f.name,
        block: blk.label,
        message: "basic block has no terminator",
      })
      continue
    }
    let last = blk.insts[blk.insts.length() - 1]
    if !last.kind.is_terminator() {
      diags.push({
        func: f.name,
        block: blk.label,
        message: "basic block does not end with a terminator",
      })
    }
    let mut seen_non_phi = false
    let preds = dom.predecessors(blk.label)
    for i in 0..<blk.insts.length() {
      let inst = blk.insts[i]
      if inst.kind.is_terminator() && i < blk.insts.length() - 1 {
        diags.push({
          func: f.name,
          block: blk.label,
          message: "terminator found before end of basic block",
        })
      }
      match inst.kind {
        @ir.Phi(_, edges) => {
          if seen_non_phi {
            diags.push({
              func: f.name,
              block: blk.label,
              message: "phi node must appear at top of basic block",
            })
          }
          if edges.length() != preds.length() {
            diags.push({
              func: f.name,
              block: blk.label,
              message: "phi edge count (\{edges.length()}) does not match predecessor count (\{preds.length()})",
            })
          }
        }
        @ir.Alloca(ty, _, _, _) => {
          seen_non_phi = true
          if ty.equal(@ir.Void) {
            diags.push({
              func: f.name,
              block: blk.label,
              message: "cannot alloca void type",
            })
          }
        }
        @ir.Load(_, ptr, _, _, _, _) => {
          seen_non_phi = true
          if !ptr.ty().is_ptr() {
            diags.push({
              func: f.name,
              block: blk.label,
              message: "load operand must be a pointer",
            })
          }
        }
        @ir.Store(_, ptr, _, _, _, _) => {
          seen_non_phi = true
          if !ptr.ty().is_ptr() {
            diags.push({
              func: f.name,
              block: blk.label,
              message: "store target must be a pointer",
            })
          }
        }
        _ => if !inst.kind.is_dbg_record() { seen_non_phi = true }
      }
      for op in collect_uses(inst.kind) {
        check_def_dominates(
          dom,
          def_blk,
          def_pos,
          blk.label,
          i,
          op,
          f.name,
          diags,
        )
      }
    }
  }
  diags
}

///|
/// Verify every function defined in a module.
pub fn verify_module(m : @ir.Module) -> Array[VerifyDiag] {
  let out : Array[VerifyDiag] = []
  for f in m.funcs {
    for d in verify_func(f) {
      out.push(d)
    }
  }
  out
}
