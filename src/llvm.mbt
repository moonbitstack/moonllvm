// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub using @ir {
  type LlvmType,
  type TypeTable,
  type StructDef,
  type CallConv,
  type Linkage,
  type Visibility,
  type DllStorage,
  type ThreadLocal,
  type AtomicOrder,
  type AtomicRmwOp,
  type SyncScope,
  type FastMath,
  type IntFlags,
  type BinOp,
  type ICmpPred,
  type FCmpPred,
  type CastOp,
  type Attr,
  type AttrSet,
  type FpVal,
  type Const,
  type Comdat,
  type ComdatKind,
  type Global,
  type Alias,
  type IFunc,
  type InlineAsm,
  type OperandBundle,
  type MetaVal,
  type MetaNode,
  type NamedMeta,
  type AttrGroup,
  type ValueId,
  type Operand,
  type PhiEdge,
  type SwitchCase,
  type DbgInfo,
  type InstKind,
  type Inst,
  type Block,
  type Intrinsic,
  type Param,
  type Func,
  type Module,
  i1_ty,
  i8_ty,
  i16_ty,
  i32_ty,
  i64_ty,
  i128_ty,
  int_ty,
  ptr_ty,
  intrinsic_name,
  intrinsic_sig,
}

///|
pub using @build {
  type IntVal,
  type FloatVal,
  type PtrVal,
  type VecVal,
  type AggVal,
  type FnVal,
  type Value,
  type Context,
  type IrBuilder,
  type ConstFolder,
  type DataLayout,
  type AlignSpec,
  trait ValueFold,
  align_up,
  int_val,
  float_val,
  ptr_val,
  vec_val,
  agg_val,
  fn_val,
}

///|
pub using @asm {type AsmError, parse_ll, print_ll, tokenize}

///|
pub using @bitcode {
  type BitError,
  type BitWriter,
  type BitCursor,
  type BitCodeAbbrev,
  type AbbrevOp,
  trait BitStream,
  align_to_32bits,
  char6_encode,
  char6_decode,
  write_bc,
  parse_bc,
}

///|
pub using @debug {
  type DiBuilder,
  type DiFile,
  type DiCompileUnit,
  type DiBasicType,
  type DiSubprogram,
  type DiLexicalBlock,
  type DiLocalVar,
  type DiLocation,
  type DiExpression,
}

///|
pub using @verify {type DomTree, type VerifyDiag, verify_func, verify_module}

///|
pub using @capi {
  type CapiError,
  type LlvmRuntimeInfo,
  type ContextRef,
  type ModuleRef,
  probe_llvm,
  materialize_to_capi,
  import_from_capi,
  verify_module_capi,
  write_bitcode_capi,
  print_ir_from_bitcode_capi,
}

///|
pub using @pass {
  type OptLevel,
  type PassPipeline,
  type CanonPass,
  trait IrRewrite,
  apply_rewrite,
  canonicalize_module,
  run_passes,
  run_passes_ir,
}

///|
pub using @target {
  type RelocMode,
  type CodeModel,
  type EmitKind,
  type TargetMachine,
  type DisasmInst,
  type BinarySection,
  type Disassembler,
  supported_triples,
  host_triple,
  host_cpu_name,
  host_cpu_features,
  link_modules,
  detect_object_format,
}

///|
pub using @orc {
  type JitSymbol,
  type SymbolTable,
  type MemCache,
  type OrcJit,
  trait SymbolResolver,
  trait ObjectMemory,
  create_lljit,
  host_add_addr,
}
