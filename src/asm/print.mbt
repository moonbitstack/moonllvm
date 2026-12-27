// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn fmt_op(op : @ir.Operand) -> String {
  match op {
    @ir.Local(id, _) => "%\{id.id}"
    @ir.Param(_, name, _) => if name.is_empty() { "%arg" } else { "%\{name}" }
    @ir.Global(name, _) => "@\{name}"
    @ir.Const(c) => c.to_ll()
    @ir.Asm(a, _) => {
      let se = if a.side_effects { " sideeffect" } else { "" }
      let al = if a.align_stack { " alignstack" } else { "" }
      "asm\{se}\{al} \"\{a.asm_text}\", \"\{a.constraints}\""
    }
  }
}

///|
fn fmt_typed_op(op : @ir.Operand) -> String {
  "\{op.ty().to_ll()} \{fmt_op(op)}"
}

///|
fn fmt_inst(inst : @ir.Inst) -> String {
  let prefix = match inst.result {
    Some(id) => if inst.kind.is_dbg_record() { "" } else { "%\{id.id} = " }
    None => ""
  }
  let body = match inst.kind {
    @ir.Ret(None) => "ret void"
    @ir.Ret(Some(v)) => "ret \{fmt_typed_op(v)}"
    @ir.Br(t) => "br label %\{t}"
    @ir.CondBr(c, t, f) => "br \{fmt_typed_op(c)}, label %\{t}, label %\{f}"
    @ir.Switch(v, def, cases) => {
      let cs = cases
        .map(fn(c) {
          "\{c.val.ty().to_ll()} \{c.val.to_ll()}, label %\{c.target}"
        })
        .join(" ")
      "switch \{fmt_typed_op(v)}, label %\{def} [ \{cs} ]"
    }
    @ir.Invoke(rty, callee, args, norm, unwind, cc) => {
      let ccs = if cc.to_ll().is_empty() { "" } else { "\{cc.to_ll()} " }
      let as_ = args.map(fmt_typed_op).join(", ")
      "invoke \{ccs}\{rty.to_ll()} \{fmt_op(callee)}(\{as_}) to label %\{norm} unwind label %\{unwind}"
    }
    @ir.Resume(v) => "resume \{fmt_typed_op(v)}"
    @ir.Unreachable => "unreachable"
    @ir.Bin(op, ifl, fmf, lhs, rhs) => {
      let fl = ifl.to_ll()
      let fm = fmf.to_ll()
      let mod_s = if !fl.is_empty() {
        " \{fl}"
      } else if !fm.is_empty() {
        " \{fm}"
      } else {
        ""
      }
      "\{op.to_ll()}\{mod_s} \{lhs.ty().to_ll()} \{fmt_op(lhs)}, \{fmt_op(rhs)}"
    }
    @ir.FNeg(fmf, v) => {
      let fm = if fmf.to_ll().is_empty() { "" } else { " \{fmf.to_ll()}" }
      "fneg\{fm} \{fmt_typed_op(v)}"
    }
    @ir.Alloca(ty, count, align, inalloca) => {
      let ia = if inalloca { "inalloca " } else { "" }
      let cnt = match count {
        Some(c) => ", \{fmt_typed_op(c)}"
        None => ""
      }
      let al = if align > 0 { ", align \{align}" } else { "" }
      "alloca \{ia}\{ty.to_ll()}\{cnt}\{al}"
    }
    @ir.Load(ty, ptr, align, vol, ord, scope) => {
      let a = if ord.to_ll().is_empty() { "" } else { "atomic " }
      let v = if vol { "volatile " } else { "" }
      let sc = if scope.to_ll().is_empty() { "" } else { " \{scope.to_ll()}" }
      let o = if ord.to_ll().is_empty() { "" } else { " \{ord.to_ll()}" }
      let al = if align > 0 { ", align \{align}" } else { "" }
      "load \{a}\{v}\{ty.to_ll()}, \{fmt_typed_op(ptr)}\{sc}\{o}\{al}"
    }
    @ir.Store(val, ptr, align, vol, ord, scope) => {
      let a = if ord.to_ll().is_empty() { "" } else { "atomic " }
      let v = if vol { "volatile " } else { "" }
      let sc = if scope.to_ll().is_empty() { "" } else { " \{scope.to_ll()}" }
      let o = if ord.to_ll().is_empty() { "" } else { " \{ord.to_ll()}" }
      let al = if align > 0 { ", align \{align}" } else { "" }
      "store \{a}\{v}\{fmt_typed_op(val)}, \{fmt_typed_op(ptr)}\{sc}\{o}\{al}"
    }
    @ir.Fence(ord, scope) => {
      let sc = if scope.to_ll().is_empty() { "" } else { " \{scope.to_ll()}" }
      "fence\{sc} \{ord.to_ll()}"
    }
    @ir.CmpXchg(ptr, cmp, newv, weak, succ, fail, scope) => {
      let w = if weak { "weak " } else { "" }
      let sc = if scope.to_ll().is_empty() { "" } else { " \{scope.to_ll()}" }
      "cmpxchg \{w}\{fmt_typed_op(ptr)}, \{fmt_typed_op(cmp)}, \{fmt_typed_op(newv)}\{sc} \{succ.to_ll()} \{fail.to_ll()}"
    }
    @ir.AtomicRmw(op, ptr, val, ord, scope, vol) => {
      let v = if vol { "volatile " } else { "" }
      let sc = if scope.to_ll().is_empty() { "" } else { " \{scope.to_ll()}" }
      "atomicrmw \{v}\{op.to_ll()} \{fmt_typed_op(ptr)}, \{fmt_typed_op(val)}\{sc} \{ord.to_ll()}"
    }
    @ir.Gep(src_ty, base, idxs, inbounds) => {
      let ib = if inbounds { " inbounds" } else { "" }
      let ix = idxs.map(fmt_typed_op).join(", ")
      "getelementptr\{ib} \{src_ty.to_ll()}, \{fmt_typed_op(base)}, \{ix}"
    }
    @ir.Cast(op, val, dest) =>
      "\{op.to_ll()} \{fmt_typed_op(val)} to \{dest.to_ll()}"
    @ir.ExtractValue(agg, idxs) => {
      let ix = idxs.map(fn(i) { i.to_string() }).join(", ")
      "extractvalue \{fmt_typed_op(agg)}, \{ix}"
    }
    @ir.InsertValue(agg, val, idxs) => {
      let ix = idxs.map(fn(i) { i.to_string() }).join(", ")
      "insertvalue \{fmt_typed_op(agg)}, \{fmt_typed_op(val)}, \{ix}"
    }
    @ir.ExtractElement(vec, idx) =>
      "extractelement \{fmt_typed_op(vec)}, \{fmt_typed_op(idx)}"
    @ir.InsertElement(vec, val, idx) =>
      "insertelement \{fmt_typed_op(vec)}, \{fmt_typed_op(val)}, \{fmt_typed_op(idx)}"
    @ir.ShuffleVector(v1, v2, mask) =>
      "shufflevector \{fmt_typed_op(v1)}, \{fmt_typed_op(v2)}, \{mask.ty().to_ll()} \{mask.to_ll()}"
    @ir.ICmp(pred, lhs, rhs) =>
      "icmp \{pred.to_ll()} \{lhs.ty().to_ll()} \{fmt_op(lhs)}, \{fmt_op(rhs)}"
    @ir.FCmp(pred, fmf, lhs, rhs) => {
      let fm = if fmf.to_ll().is_empty() { "" } else { " \{fmf.to_ll()}" }
      "fcmp\{fm} \{pred.to_ll()} \{lhs.ty().to_ll()} \{fmt_op(lhs)}, \{fmt_op(rhs)}"
    }
    @ir.Phi(ty, edges) => {
      let es = edges
        .map(fn(e) { "[ \{fmt_op(e.val)}, %\{e.block} ]" })
        .join(", ")
      "phi \{ty.to_ll()} \{es}"
    }
    @ir.Select(fmf, c, tv, fv) => {
      let fm = if fmf.to_ll().is_empty() { "" } else { " \{fmf.to_ll()}" }
      "select\{fm} \{fmt_typed_op(c)}, \{fmt_typed_op(tv)}, \{fmt_typed_op(fv)}"
    }
    @ir.Freeze(v) => "freeze \{fmt_typed_op(v)}"
    @ir.Call(rty, callee, args, cc, tail, _) => {
      let t = if tail { "tail " } else { "" }
      let ccs = if cc.to_ll().is_empty() { "" } else { "\{cc.to_ll()} " }
      let as_ = args.map(fmt_typed_op).join(", ")
      "\{t}call \{ccs}\{rty.to_ll()} \{fmt_op(callee)}(\{as_})"
    }
    @ir.LandingPad(ty, cleanup, _) => {
      let c = if cleanup { " cleanup" } else { "" }
      "landingpad \{ty.to_ll()}\{c}"
    }
    @ir.VAArg(v, ty) => "va_arg \{fmt_typed_op(v)}, \{ty.to_ll()}"
    @ir.DbgValue(v, info) =>
      "  #dbg_value(\{fmt_typed_op(v)}, !\{info.var_meta}, !\{info.expr_meta}, !\{info.loc_meta})"
    @ir.DbgDeclare(v, info) =>
      "  #dbg_declare(\{fmt_typed_op(v)}, !\{info.var_meta}, !\{info.expr_meta}, !\{info.loc_meta})"
    _ => "unreachable"
  }
  let loc = match inst.dbg_loc {
    Some(id) => ", !dbg !\{id}"
    None => ""
  }
  if inst.kind.is_dbg_record() {
    body
  } else {
    "  \{prefix}\{body}\{loc}"
  }
}

///|
/// Canonical deterministic LLVM `.ll` text printer compatible with `llvm-as` (LLVM 18–21).
pub fn print_ll(m : @ir.Module) -> String {
  let buf = StringBuilder()
  if !m.source_filename.is_empty() {
    buf.write_string("source_filename = \"\{m.source_filename}\"\n")
  }
  if !m.datalayout.is_empty() {
    buf.write_string("target datalayout = \"\{m.datalayout}\"\n")
  }
  if !m.target_triple.is_empty() {
    buf.write_string("target triple = \"\{m.target_triple}\"\n")
  }
  for _, def in m.types.named {
    if def.opaque_ {
      buf.write_string("%\{def.name} = type opaque\n")
    } else {
      let body = @ir.LlvmType::Struct(def.fields, def.packed).to_ll()
      buf.write_string("%\{def.name} = type \{body}\n")
    }
  }
  for g in m.globals {
    let lnk = if g.linkage.to_ll().is_empty() {
      ""
    } else {
      "\{g.linkage.to_ll()} "
    }
    let kind = if g.is_constant { "constant" } else { "global" }
    let init = match g.init {
      Some(c) => " \{c.to_ll()}"
      None => ""
    }
    let al = if g.align > 0 { ", align \{g.align}" } else { "" }
    buf.write_string(
      "@\{g.name} = \{lnk}\{kind} \{g.value_ty.to_ll()}\{init}\{al}\n",
    )
  }
  for f in m.funcs {
    let kw = if f.is_declaration() { "declare" } else { "define" }
    let lnk = if f.linkage.to_ll().is_empty() {
      ""
    } else {
      "\{f.linkage.to_ll()} "
    }
    let cc = if f.call_conv.to_ll().is_empty() {
      ""
    } else {
      "\{f.call_conv.to_ll()} "
    }
    let params = f.params
      .map(fn(p) {
        if f.is_declaration() || p.name.is_empty() {
          p.ty.to_ll()
        } else {
          "\{p.ty.to_ll()} %\{p.name}"
        }
      })
      .join(", ")
    let vararg = if f.vararg {
      if f.params.is_empty() {
        "..."
      } else {
        ", ..."
      }
    } else {
      ""
    }
    buf.write_string(
      "\n\{kw} \{lnk}\{cc}\{f.ret_ty.to_ll()} @\{f.name}(\{params}\{vararg})",
    )
    if f.is_declaration() {
      buf.write_string("\n")
    } else {
      buf.write_string(" {\n")
      for blk in f.blocks {
        buf.write_string("\{blk.label}:\n")
        for inst in blk.insts {
          buf.write_string(fmt_inst(inst))
          buf.write_string("\n")
        }
      }
      buf.write_string("}\n")
    }
  }
  if !m.attr_groups.is_empty() {
    buf.write_string("\n")
    for ag in m.attr_groups {
      buf.write_string("attributes #\{ag.id} = { \{ag.attrs.to_ll()} }\n")
    }
  }
  if !m.named_meta.is_empty() {
    buf.write_string("\n")
    for nm in m.named_meta {
      let ns = nm.nodes.map(fn(n) { "!\{n}" }).join(", ")
      buf.write_string("!\{nm.name} = !{\{ns}}\n")
    }
  }
  if !m.meta_nodes.is_empty() {
    buf.write_string("\n")
    for n in m.meta_nodes {
      let d = if n.distinct { "distinct " } else { "" }
      let items = n.items
        .map(fn(it) {
          match it {
            @ir.Str(s) => "!\"\{s}\""
            @ir.NodeRef(id) => "!\{id}"
            @ir.TypeVal(ty, c) => "\{ty.to_ll()} \{c.to_ll()}"
            @ir.Empty => "null"
          }
        })
        .join(", ")
      if n.tag.is_empty() {
        buf.write_string("!\{n.id} = \{d}!{\{items}}\n")
      } else {
        buf.write_string("!\{n.id} = \{d}!\{n.tag}(\{items})\n")
      }
    }
  }
  buf.to_string()
}
