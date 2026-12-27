// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Cooper-Harvey-Kennedy iterative dominator tree over a function CFG.
pub struct DomTree {
  index : Map[String, Int32]
  labels : Array[String]
  preds : Array[Array[Int32]]
  idom : Array[Int32]
}

///|
pub fn DomTree::build(f : @ir.Func) -> DomTree {
  let n = f.blocks.length()
  let index : Map[String, Int32] = Map([])
  let labels : Array[String] = []
  let preds : Array[Array[Int32]] = []
  for i in 0..<n {
    index[f.blocks[i].label] = i
    labels.push(f.blocks[i].label)
    preds.push([])
  }
  for i in 0..<n {
    match f.blocks[i].terminator() {
      Some(term) =>
        for s in term.kind.successors() {
          match index.get(s) {
            Some(j) => preds[j].push(i)
            None => ()
          }
        }
      None => ()
    }
  }
  let idom : Array[Int32] = Array::make(n, -1)
  if n > 0 {
    idom[0] = 0
    let mut changed = true
    while changed {
      changed = false
      for i in 1..<n {
        let ps = preds[i]
        let mut new_idom = -1
        for p in ps {
          if idom[p] != -1 {
            new_idom = p
            break
          }
        }
        if new_idom == -1 {
          continue
        }
        for p in ps {
          if p == new_idom || idom[p] == -1 {
            continue
          }
          let mut a = p
          let mut b = new_idom
          while a != b {
            while a > b {
              a = idom[a]
            }
            while b > a {
              b = idom[b]
            }
          }
          new_idom = a
        }
        if idom[i] != new_idom {
          idom[i] = new_idom
          changed = true
        }
      }
    }
  }
  { index, labels, preds, idom, }
}

///|
/// Return true if basic block `a` dominates basic block `b`.
pub fn DomTree::dominates(self : DomTree, a : String, b : String) -> Bool {
  match (self.index.get(a), self.index.get(b)) {
    (Some(ia), Some(ib)) => {
      if self.idom[ib] == -1 {
        return false
      }
      let mut cur = ib
      while true {
        if cur == ia {
          return true
        }
        let next = self.idom[cur]
        if next == cur || next == -1 {
          return false
        }
        cur = next
      }
      false
    }
    _ => false
  }
}

///|
/// Return predecessor labels of a basic block.
pub fn DomTree::predecessors(self : DomTree, label : String) -> Array[String] {
  match self.index.get(label) {
    Some(i) => self.preds[i].map(fn(p) { self.labels[p] })
    None => []
  }
}
