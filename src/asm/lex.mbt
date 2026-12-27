// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) enum TokKind {
  Ident(String)
  Global(String)
  Local(String)
  AttrRef(String)
  MetaRef(String)
  Str(String)
  Int(String)
  Float(String)
  Label(String)
  Punct(String)
  Eof
}

///|
pub(all) struct Tok {
  kind : TokKind
  span : @moonpsec.Span
  line : Int32
  col : Int32
}

///|
fn is_ident_start(c : Char) -> Bool {
  (c >= 'a' && c <= 'z') ||
  (c >= 'A' && c <= 'Z') ||
  c == '_' ||
  c == '.' ||
  c == '$'
}

///|
fn is_ident_cont(c : Char) -> Bool {
  is_ident_start(c) || (c >= '0' && c <= '9') || c == '-'
}

///|
fn is_digit(c : Char) -> Bool {
  c >= '0' && c <= '9'
}

///|
fn read_quoted(src : String, start : Int32) -> (String, Int32) {
  let buf = StringBuilder()
  let mut i = start + 1
  while i < src.length() {
    let c = src.get_char(i).unwrap()
    if c == '"' {
      return (buf.to_string(), i + 1)
    }
    if c == '\\' && i + 1 < src.length() {
      buf.write_char(c)
      buf.write_char(src.get_char(i + 1).unwrap())
      i = i + 2
    } else {
      buf.write_char(c)
      i = i + 1
    }
  }
  (buf.to_string(), i)
}

///|
fn read_name(src : String, start : Int32) -> (String, Int32) {
  if start < src.length() && src.get_char(start).unwrap() == '"' {
    return read_quoted(src, start)
  }
  let mut i = start
  while i < src.length() && is_ident_cont(src.get_char(i).unwrap()) {
    i = i + 1
  }
  (src.clamped_view(start~, end=i).to_owned(), i)
}

///|
/// Tokenize LLVM `.ll` assembly text into tokens carrying `@moonpsec.Span`.
pub fn tokenize(src : String) -> Array[Tok] {
  let file_id : @moonpsec.FileId = { id: 0, }
  let out : Array[Tok] = []
  let mut i = 0
  let mut line = 1
  let mut col = 1
  let len = src.length()
  while i < len {
    let c = src.get_char(i).unwrap()
    if c == ' ' || c == '\t' || c == '\r' {
      i = i + 1
      col = col + 1
      continue
    }
    if c == '\n' {
      i = i + 1
      line = line + 1
      col = 1
      continue
    }
    if c == ';' {
      while i < len && src.get_char(i).unwrap() != '\n' {
        i = i + 1
      }
      continue
    }
    let start = i
    let sline = line
    let scol = col
    let (kind, next) = match c {
      '@' => {
        let (name, n) = read_name(src, i + 1)
        (Global(name), n)
      }
      '%' => {
        let (name, n) = read_name(src, i + 1)
        (Local(name), n)
      }
      '#' => {
        let (name, n) = read_name(src, i + 1)
        (AttrRef(name), n)
      }
      '!' => {
        let (name, n) = read_name(src, i + 1)
        (MetaRef(name), n)
      }
      '"' => {
        let (s, n) = read_quoted(src, i)
        (Str(s), n)
      }
      '<' =>
        if i + 1 < len && src.get_char(i + 1).unwrap() == '{' {
          (Punct("<{"), i + 2)
        } else {
          (Punct("<"), i + 1)
        }
      '}' =>
        if i + 1 < len && src.get_char(i + 1).unwrap() == '>' {
          (Punct("}>"), i + 2)
        } else {
          (Punct("}"), i + 1)
        }
      '{' | '(' | ')' | '[' | ']' | '>' | ',' | '=' | '*' | ':' =>
        (Punct(c.to_string()), i + 1)
      '.' =>
        if i + 2 < len &&
          src.get_char(i + 1).unwrap() == '.' &&
          src.get_char(i + 2).unwrap() == '.' {
          (Punct("..."), i + 3)
        } else {
          let (name, n) = read_name(src, i)
          (Ident(name), n)
        }
      _ =>
        if is_digit(c) ||
          (c == '-' && i + 1 < len && is_digit(src.get_char(i + 1).unwrap())) {
          let mut j = i + 1
          let mut is_fp = false
          while j < len {
            let ch = src.get_char(j).unwrap()
            if is_ident_cont(ch) {
              if ch == '.' ||
                ch == 'x' ||
                ch == 'X' ||
                ch == 'H' ||
                ch == 'R' ||
                ch == 'L' ||
                ch == 'K' {
                is_fp = true
              }
              j = j + 1
            } else {
              break
            }
          }
          let txt = src.clamped_view(start=i, end=j).to_owned()
          if j < len && src.get_char(j).unwrap() == ':' {
            (Label(txt), j + 1)
          } else if is_fp {
            (Float(txt), j)
          } else {
            (Int(txt), j)
          }
        } else if is_ident_start(c) {
          let (name, n) = read_name(src, i)
          if n < len && src.get_char(n).unwrap() == ':' {
            (Label(name), n + 1)
          } else {
            (Ident(name), n)
          }
        } else {
          (Punct(c.to_string()), i + 1)
        }
    }
    let span = @moonpsec.Span::new(file_id, start, next)
    out.push({ kind, span, line: sline, col: scol, })
    col = col + (next - start)
    i = next
  }
  out.push({
    kind: Eof,
    span: @moonpsec.Span::new(file_id, len, len),
    line,
    col,
  })
  out
}
