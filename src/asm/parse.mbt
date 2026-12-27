// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) suberror AsmError {
  Syntax(String, Int32, Int32)
}

///|
pub impl Show for AsmError with fn output(self, logger) {
  match self {
    Syntax(msg, line, col) => logger.write_string("line \{line}:\{col}: \{msg}")
  }
}

///|
priv struct Parser {
  toks : Array[Tok]
  mut pos : Int32
}

///|
fn Parser::peek(self : Parser) -> Tok {
  if self.pos < self.toks.length() {
    self.toks[self.pos]
  } else {
    self.toks[self.toks.length() - 1]
  }
}

///|
fn Parser::next(self : Parser) -> Tok {
  let t = self.peek()
  if self.pos < self.toks.length() - 1 {
    self.pos = self.pos + 1
  }
  t
}

///|
fn Parser::expect_punct(self : Parser, p : String) -> Unit raise AsmError {
  let t = self.next()
  match t.kind {
    Punct(s) if s == p => ()
    _ => raise Syntax("expected '\{p}'", t.line, t.col)
  }
}

///|
fn parse_i64_str(s : String) -> Int64 {
  let neg = s.has_prefix("-")
  let body = if neg { s.clamped_view(start=1).to_owned() } else { s }
  let mut v = 0L
  for i in 0..<body.length() {
    let c = body.get_char(i).unwrap()
    if c >= '0' && c <= '9' {
      v = v * 10L + (c.to_int() - '0'.to_int()).to_int64()
    }
  }
  if neg {
    -v
  } else {
    v
  }
}

///|
fn Parser::parse_ty(self : Parser) -> @ir.LlvmType raise AsmError {
  let t = self.next()
  match t.kind {
    Ident("void") => @ir.Void
    Ident("half") => @ir.Half
    Ident("bfloat") => @ir.BFloat
    Ident("float") => @ir.Float
    Ident("double") => @ir.Double
    Ident("fp128") => @ir.Fp128
    Ident("x86_fp80") => @ir.X86Fp80
    Ident("label") => @ir.Label
    Ident("token") => @ir.Token
    Ident("metadata") => @ir.Metadata
    Ident("ptr") =>
      match self.peek().kind {
        Ident("addrspace") => {
          let _ = self.next()
          self.expect_punct("(")
          let n = match self.next().kind {
            Int(s) => parse_i64_str(s).to_int()
            _ => 0
          }
          self.expect_punct(")")
          @ir.Ptr(n)
        }
        _ => @ir.Ptr(0)
      }
    Ident(s) if s.has_prefix("i") && s.length() > 1 => {
      let bits = parse_i64_str(s.clamped_view(start=1).to_owned()).to_int()
      @ir.int_ty(bits)
    }
    Local(name) => @ir.NamedStruct(name)
    Punct("[") => {
      let n = match self.next().kind {
        Int(s) => parse_i64_str(s)
        _ => 0L
      }
      let _ = self.next() // x
      let elem = self.parse_ty()
      self.expect_punct("]")
      @ir.Array(n, elem)
    }
    Punct("<") => {
      let scalable = match self.peek().kind {
        Ident("vscale") => {
          let _ = self.next()
          let _ = self.next() // x
          true
        }
        _ => false
      }
      let n = match self.next().kind {
        Int(s) => parse_i64_str(s).to_int()
        _ => 1
      }
      let _ = self.next() // x
      let elem = self.parse_ty()
      self.expect_punct(">")
      if scalable {
        @ir.ScalableVector(n, elem)
      } else {
        @ir.Vector(n, elem)
      }
    }
    Punct("{") | Punct("<{") => {
      let packed = match t.kind {
        Punct("<{") => true
        _ => false
      }
      let close = if packed { "}>" } else { "}" }
      let fields : Array[@ir.LlvmType] = []
      while true {
        match self.peek().kind {
          Punct(s) if s == close => {
            let _ = self.next()
            break
          }
          Punct(",") => {
            let _ = self.next()
          }
          Eof => raise Syntax("unterminated struct type", t.line, t.col)
          _ => fields.push(self.parse_ty())
        }
      }
      @ir.Struct(fields, packed)
    }
    _ => raise Syntax("unexpected token in type", t.line, t.col)
  }
}

///|
fn parse_binop(s : String) -> @ir.BinOp? {
  match s {
    "add" => Some(@ir.Add)
    "sub" => Some(@ir.Sub)
    "mul" => Some(@ir.Mul)
    "udiv" => Some(@ir.UDiv)
    "sdiv" => Some(@ir.SDiv)
    "urem" => Some(@ir.URem)
    "srem" => Some(@ir.SRem)
    "shl" => Some(@ir.Shl)
    "lshr" => Some(@ir.LShr)
    "ashr" => Some(@ir.AShr)
    "and" => Some(@ir.And)
    "or" => Some(@ir.Or)
    "xor" => Some(@ir.Xor)
    "fadd" => Some(@ir.FAdd)
    "fsub" => Some(@ir.FSub)
    "fmul" => Some(@ir.FMul)
    "fdiv" => Some(@ir.FDiv)
    "frem" => Some(@ir.FRem)
    _ => None
  }
}

///|
fn Parser::parse_operand(
  self : Parser,
  ty : @ir.LlvmType,
  locals : Map[String, @ir.Operand],
) -> @ir.Operand raise AsmError {
  let t = self.next()
  match t.kind {
    Int(s) => @ir.Const(@ir.Int(ty, parse_i64_str(s)))
    Ident("true") => @ir.Const(@ir.Const::i1(true))
    Ident("false") => @ir.Const(@ir.Const::i1(false))
    Ident("null") => @ir.Const(@ir.Null(ty))
    Ident("zeroinitializer") => @ir.Const(@ir.ZeroInit(ty))
    Ident("undef") => @ir.Const(@ir.Undef(ty))
    Ident("poison") => @ir.Const(@ir.Poison(ty))
    Global(name) => @ir.Global(name, ty)
    Local(name) =>
      match locals.get(name) {
        Some(op) => op
        None => @ir.Local(@ir.ValueId::new(parse_i64_str(name).to_int()), ty)
      }
    _ => raise Syntax("expected operand", t.line, t.col)
  }
}

///|
/// Parse LLVM `.ll` assembly text into an `@ir.Module`.
pub fn parse_ll(src : String) -> @ir.Module raise AsmError {
  let toks = tokenize(src)
  let p : Parser = { toks, pos: 0, }
  let m = @ir.Module::new("parsed")
  while true {
    match p.peek().kind {
      Eof => break
      Ident("source_filename") => {
        let _ = p.next()
        p.expect_punct("=")
        match p.next().kind {
          Str(s) => m.source_filename = s
          _ => ()
        }
      }
      Ident("target") => {
        let _ = p.next()
        let what = p.next()
        p.expect_punct("=")
        match (what.kind, p.next().kind) {
          (Ident("datalayout"), Str(s)) => m.datalayout = s
          (Ident("triple"), Str(s)) => m.target_triple = s
          _ => ()
        }
      }
      Ident("define") => {
        let _ = p.next()
        p.parse_func(m, false)
      }
      Ident("declare") => {
        let _ = p.next()
        p.parse_func(m, true)
      }
      _ => {
        let _ = p.next()
      }
    }
  }
  m
}
