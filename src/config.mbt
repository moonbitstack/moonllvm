// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Unified error type implementing `@moonward.ErrorClassified` (Refused / Exceeded / Broken).
pub(all) suberror LlvmError {
  Refused(String)
  Exceeded(String)
  Broken(String)
  LlvmUnavailable(String)
}

///|
pub impl Show for LlvmError with fn output(self, logger) {
  match self {
    Refused(msg) => logger.write_string("Refused: \{msg}")
    Exceeded(msg) => logger.write_string("Exceeded: \{msg}")
    Broken(msg) => logger.write_string("Broken: \{msg}")
    LlvmUnavailable(msg) => logger.write_string("LlvmUnavailable: \{msg}")
  }
}

///|
pub fn LlvmError::error_class(self : LlvmError) -> @moonward.ErrorClass {
  match self {
    Refused(_) => @moonward.Refused
    Exceeded(_) => @moonward.Exceeded
    Broken(_) | LlvmUnavailable(_) => @moonward.Broken
  }
}

///|
pub impl @moonward.ErrorClassified for LlvmError with fn error_class(self) {
  self.error_class()
}

///|
/// Safety limits for Bitcode `.bc` container parsing to prevent zip/block bombs.
#derive(Eq)
pub(all) struct BitcodeLimits {
  max_bytes : Int32
  max_depth : Int32
  max_records : Int32
  max_abbrev_ops : Int32
}

///|
pub fn BitcodeLimits::default() -> BitcodeLimits {
  {
    max_bytes: 67108864,
    max_depth: 64,
    max_records: 1000000,
    max_abbrev_ops: 256,
  }
}

///|
#callsite(autofill(loc))
pub fn BitcodeLimits::resolve(
  base~ : BitcodeLimits = BitcodeLimits::default(),
  max_bytes? : Int32,
  max_depth? : Int32,
  max_records? : Int32,
  max_abbrev_ops? : Int32,
  wins~ : @moonknob.Wins = @moonknob.Extra,
  loc~ : SourceLoc,
) -> BitcodeLimits {
  let _ = loc
  let m = @moonknob.Merge::new(wins)
  {
    max_bytes: m.pick("max_bytes", base.max_bytes, max_bytes),
    max_depth: m.pick("max_depth", base.max_depth, max_depth),
    max_records: m.pick("max_records", base.max_records, max_records),
    max_abbrev_ops: m.pick(
      "max_abbrev_ops",
      base.max_abbrev_ops,
      max_abbrev_ops,
    ),
  }
}

///|
/// Three-layer configuration (`Preset < Config < Flat`) for LLVM IR, Bitcode, and native libLLVM loading.
#derive(Eq)
pub(all) struct LlvmConfig {
  lib_path : String
  target_triple : String
  datalayout : String
  opt_level : Int32
  limits : BitcodeLimits
}

///|
pub fn LlvmConfig::default() -> LlvmConfig {
  {
    lib_path: "",
    target_triple: "",
    datalayout: "",
    opt_level: 2,
    limits: BitcodeLimits::default(),
  }
}

///|
#callsite(autofill(loc))
pub fn LlvmConfig::resolve(
  base~ : LlvmConfig = LlvmConfig::default(),
  lib_path? : String,
  target_triple? : String,
  datalayout? : String,
  opt_level? : Int32,
  limits? : BitcodeLimits,
  wins~ : @moonknob.Wins = @moonknob.Extra,
  loc~ : SourceLoc,
) -> LlvmConfig {
  let _ = loc
  let m = @moonknob.Merge::new(wins)
  {
    lib_path: m.pick("lib_path", base.lib_path, lib_path),
    target_triple: m.pick("target_triple", base.target_triple, target_triple),
    datalayout: m.pick("datalayout", base.datalayout, datalayout),
    opt_level: m.pick("opt_level", base.opt_level, opt_level),
    limits: m.pick("limits", base.limits, limits),
  }
}
