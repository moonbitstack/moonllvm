// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn Parser::parse_func(
  self : Parser,
  m : @ir.Module,
  is_decl : Bool,
) -> Unit raise AsmError {
  let ret_ty = self.parse_ty()
  let name = match self.next().kind {
    Global(n) => n
    _ =>
      raise Syntax("expected function name", self.peek().line, self.peek().col)
  }
  self.expect_punct("(")
  let params : Array[@ir.Param] = []
  let locals : Map[String, @ir.Operand] = Map([])
  let mut vararg = false
  while true {
    match self.peek().kind {
      Punct(")") => {
        let _ = self.next()
        break
      }
      Punct(",") => {
        let _ = self.next()
      }
      Punct("...") => {
        let _ = self.next()
        vararg = true
      }
      _ => {
        let pty = self.parse_ty()
        let pname = match self.peek().kind {
          Local(n) => {
            let _ = self.next()
            n
          }
          _ => ""
        }
        let idx = params.length()
        params.push(@ir.Param::new(pty, name=pname))
        if !pname.is_empty() {
          locals[pname] = @ir.Param(idx, pname, pty)
        }
      }
    }
  }
  let f = @ir.Func::new(name, ret_ty, params, vararg~)
  m.add_func(f)
  if is_decl {
    return
  }
  self.expect_punct("{")
  let mut cur = f.add_block("entry")
  let mut first_block = true
  while true {
    match self.peek().kind {
      Punct("}") => {
        let _ = self.next()
        break
      }
      Label(lbl) => {
        let _ = self.next()
        if first_block && cur.insts.is_empty() {
          f.blocks.pop() |> ignore
        }
        first_block = false
        cur = f.add_block(lbl)
      }
      Eof =>
        raise Syntax(
          "unterminated function body",
          self.peek().line,
          self.peek().col,
        )
      _ => {
        first_block = false
        let mut lhs_name = ""
        match self.peek().kind {
          Local(n) => {
            lhs_name = n
            let _ = self.next()
            self.expect_punct("=")
          }
          _ => ()
        }
        let op_tok = self.next()
        let op_name = match op_tok.kind {
          Ident(s) => s
          _ =>
            raise Syntax("expected instruction opcode", op_tok.line, op_tok.col)
        }
        if op_name == "ret" {
          match self.peek().kind {
            Ident("void") => {
              let _ = self.next()
              cur.push(@ir.Inst::new(@ir.Ret(None)))
            }
            _ => {
              let ty = self.parse_ty()
              let v = self.parse_operand(ty, locals)
              cur.push(@ir.Inst::new(@ir.Ret(Some(v))))
            }
          }
        } else if op_name == "br" {
          match self.peek().kind {
            Ident("label") => {
              let _ = self.next()
              let lbl = match self.next().kind {
                Local(n) => n
                _ => "exit"
              }
              cur.push(@ir.Inst::new(@ir.Br(lbl)))
            }
            _ => {
              let cty = self.parse_ty()
              let cond = self.parse_operand(cty, locals)
              self.expect_punct(",")
              let _ = self.next()
              let tlbl = match self.next().kind {
                Local(n) => n
                _ => "then"
              }
              self.expect_punct(",")
              let _ = self.next()
              let flbl = match self.next().kind {
                Local(n) => n
                _ => "else"
              }
              cur.push(@ir.Inst::new(@ir.CondBr(cond, tlbl, flbl)))
            }
          }
        } else if op_name == "unreachable" {
          cur.push(@ir.Inst::new(@ir.Unreachable))
        } else {
          match parse_binop(op_name) {
            Some(bop) => {
              let mut nsw = false
              let mut nuw = false
              let mut exact = false
              while true {
                match self.peek().kind {
                  Ident("nsw") => {
                    nsw = true
                    let _ = self.next()
                  }
                  Ident("nuw") => {
                    nuw = true
                    let _ = self.next()
                  }
                  Ident("exact") => {
                    exact = true
                    let _ = self.next()
                  }
                  _ => break
                }
              }
              let ty = self.parse_ty()
              let a = self.parse_operand(ty, locals)
              self.expect_punct(",")
              let b = self.parse_operand(ty, locals)
              let id = f.fresh_id()
              if !lhs_name.is_empty() {
                locals[lhs_name] = @ir.Local(id, ty)
              }
              cur.push(
                @ir.Inst::new(
                  @ir.Bin(bop, { nsw, nuw, exact, }, @ir.FastMath::none(), a, b),
                  ty~,
                  result=Some(id),
                  name=lhs_name,
                ),
              )
            }
            None =>
              raise Syntax(
                "unsupported opcode '\{op_name}'",
                op_tok.line,
                op_tok.col,
              )
          }
        }
      }
    }
  }
}
