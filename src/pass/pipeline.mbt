// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub(all) enum OptLevel {
  O0
  O1
  O2
  O3
  Os
  Oz
}

///|
pub fn OptLevel::to_pipeline(self : OptLevel) -> String {
  match self {
    O0 => "default<O0>"
    O1 => "default<O1>"
    O2 => "default<O2>"
    O3 => "default<O3>"
    Os => "default<Os>"
    Oz => "default<Oz>"
  }
}

///|
/// New Pass Manager pipeline configuration wrapping `LLVMRunPasses`.
pub(all) struct PassPipeline {
  spec : String
  verify_each : Bool
  loop_vectorize : Bool
  slp_vectorize : Bool
  unroll_loops : Bool
}

///|
pub fn PassPipeline::preset(level : OptLevel) -> PassPipeline {
  let vec = match level {
    O2 | O3 => true
    _ => false
  }
  {
    spec: level.to_pipeline(),
    verify_each: false,
    loop_vectorize: vec,
    slp_vectorize: vec,
    unroll_loops: match level {
      O3 => true
      _ => false
    },
  }
}

///|
pub fn PassPipeline::custom(spec : String) -> PassPipeline {
  {
    spec,
    verify_each: false,
    loop_vectorize: false,
    slp_vectorize: false,
    unroll_loops: false,
  }
}

///|
/// Run LLVM New Pass Manager directly on textual `.ll` IR and return the optimized IR text.
pub fn run_passes_ir(
  ir_text : String,
  pipeline : PassPipeline,
  triple~ : String = "",
  lib_path~ : String = "",
) -> String raise @capi.CapiError {
  let info = @capi.probe_llvm(lib_path~)
  if !info.available {
    raise @capi.LlvmUnavailable(
      "LLVMRunPasses('\{pipeline.spec}') requires runtime libLLVM",
    )
  }
  let res = @capi.capi_run_passes_raw(
    ir_text,
    pipeline.spec,
    triple,
    pipeline.verify_each,
    pipeline.loop_vectorize,
    pipeline.slp_vectorize,
    pipeline.unroll_loops,
    lib_path,
  )
  if res.has_prefix("ERR:UNAVAILABLE") {
    raise @capi.LlvmUnavailable(
      "LLVMRunPasses('\{pipeline.spec}') requires runtime libLLVM",
    )
  }
  if res.has_prefix("ERR:") {
    raise @capi.VerifyFailed(res)
  }
  res
}

///|
/// Run pure-MoonBit canonicalization followed by real LLVM New Pass Manager `LLVMRunPasses`.
pub fn run_passes(
  m : @ir.Module,
  pipeline : PassPipeline,
  lib_path~ : String = "",
) -> String raise @capi.CapiError {
  let _ = canonicalize_module(m)
  let ir_text = @asm.print_ll(m)
  run_passes_ir(ir_text, pipeline, triple=m.target_triple, lib_path~)
}
