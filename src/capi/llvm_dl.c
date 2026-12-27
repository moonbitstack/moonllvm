// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

#include <moonbit.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>

#ifdef _WIN32
#include <windows.h>
typedef HMODULE dl_handle_t;
static dl_handle_t dl_open_lib(const char *path) { return LoadLibraryA(path); }
static void *dl_sym(dl_handle_t h, const char *name) { return (void *)GetProcAddress(h, name); }
static void dl_close_lib(dl_handle_t h) { if (h) FreeLibrary(h); }
#else
#include <dlfcn.h>
typedef void *dl_handle_t;
static dl_handle_t dl_open_lib(const char *path) { return dlopen(path, RTLD_NOW | RTLD_LOCAL); }
static void *dl_sym(dl_handle_t h, const char *name) { return dlsym(h, name); }
static void dl_close_lib(dl_handle_t h) { if (h) dlclose(h); }
#endif

static char *dup_bytes_cstr(moonbit_bytes_t b) {
  int32_t len = Moonbit_array_length(b);
  char *s = (char *)malloc((size_t)len + 1);
  if (!s) return NULL;
  if (len > 0) memcpy(s, b, (size_t)len);
  s[len] = '\0';
  return s;
}

static moonbit_bytes_t make_bytes_from_mem(const void *ptr, size_t len) {
  moonbit_bytes_t out = moonbit_make_bytes((int32_t)len, 0);
  if (len > 0 && ptr) memcpy(out, ptr, len);
  return out;
}

static moonbit_bytes_t make_bytes_from_cstr(const char *s) {
  if (!s) return moonbit_make_bytes(0, 0);
  return make_bytes_from_mem(s, strlen(s));
}

static const char *g_candidates[] = {
  "libLLVM-21.so",
  "libLLVM-22.so",
  "libLLVM-20.so",
  "libLLVM-19.so",
  "libLLVM-18.so",
  "/usr/lib/llvm-21/lib/libLLVM.so",
  "/usr/lib/x86_64-linux-gnu/libLLVM-21.so",
  "/usr/lib/x86_64-linux-gnu/libLLVM-22.so",
  "/usr/lib/x86_64-linux-gnu/libLLVM-18.so",
  "libLLVM.so",
  "libLLVM.dylib",
  "/opt/homebrew/opt/llvm/lib/libLLVM.dylib",
  "LLVM-C.dll",
  NULL
};

static dl_handle_t g_default_handle = NULL;
static char g_default_path[512];
static int g_default_tried = 0;

static dl_handle_t open_llvm(const char *explicit_path, char *out_path, size_t out_cap) {
  if (explicit_path && explicit_path[0] != '\0') {
    dl_handle_t h = dl_open_lib(explicit_path);
    if (h && out_path && out_cap > 0) {
      snprintf(out_path, out_cap, "%s", explicit_path);
    }
    return h;
  }
  if (g_default_handle) {
    if (out_path && out_cap > 0) snprintf(out_path, out_cap, "%s", g_default_path);
    return g_default_handle;
  }
  if (g_default_tried) return NULL;
  g_default_tried = 1;
  const char *envp = getenv("LLVM_SYS_LIB_PATH");
  if (envp && envp[0] != '\0') {
    dl_handle_t h = dl_open_lib(envp);
    if (h) {
      g_default_handle = h;
      snprintf(g_default_path, sizeof(g_default_path), "%s", envp);
      if (out_path && out_cap > 0) snprintf(out_path, out_cap, "%s", g_default_path);
      return h;
    }
  }
  for (int i = 0; g_candidates[i] != NULL; i++) {
    dl_handle_t h = dl_open_lib(g_candidates[i]);
    if (h) {
      g_default_handle = h;
      snprintf(g_default_path, sizeof(g_default_path), "%s", g_candidates[i]);
      if (out_path && out_cap > 0) snprintf(out_path, out_cap, "%s", g_default_path);
      return h;
    }
  }
  return NULL;
}

static void maybe_close(dl_handle_t h, const char *explicit_path) {
  if (explicit_path && explicit_path[0] != '\0' && h) {
    dl_close_lib(h);
  }
}

static void init_targets(dl_handle_t h) {
  typedef void (*fn_init)(void);
  const char *names[] = {
    "LLVMInitializeX86TargetInfo", "LLVMInitializeX86Target",
    "LLVMInitializeX86TargetMC", "LLVMInitializeX86AsmPrinter",
    "LLVMInitializeX86AsmParser", "LLVMInitializeX86Disassembler",
    "LLVMInitializeAArch64TargetInfo", "LLVMInitializeAArch64Target",
    "LLVMInitializeAArch64TargetMC", "LLVMInitializeAArch64AsmPrinter",
    "LLVMInitializeAArch64Disassembler",
    "LLVMInitializeRISCVTargetInfo", "LLVMInitializeRISCVTarget",
    "LLVMInitializeRISCVTargetMC", "LLVMInitializeRISCVAsmPrinter",
    "LLVMInitializeRISCVDisassembler",
    "LLVMInitializeWebAssemblyTargetInfo", "LLVMInitializeWebAssemblyTarget",
    "LLVMInitializeWebAssemblyTargetMC", "LLVMInitializeWebAssemblyAsmPrinter",
    "LLVMInitializeWebAssemblyDisassembler",
    "LLVMInitializeLoongArchTargetInfo", "LLVMInitializeLoongArchTarget",
    "LLVMInitializeLoongArchTargetMC", "LLVMInitializeLoongArchAsmPrinter",
    "LLVMInitializeLoongArchDisassembler",
    NULL
  };
  for (int i = 0; names[i] != NULL; i++) {
    fn_init fn = (fn_init)dl_sym(h, names[i]);
    if (fn) fn();
  }
}

static int parse_ir_module(
  dl_handle_t h,
  void *ctx,
  const char *ir,
  size_t ir_len,
  void **out_mod,
  char **out_err
) {
  typedef void *(*fn_membuf)(const char *, size_t, const char *);
  typedef int (*fn_parse_ir)(void *, void *, void **, char **);
  fn_membuf create_buf = (fn_membuf)dl_sym(h, "LLVMCreateMemoryBufferWithMemoryRangeCopy");
  fn_parse_ir parse_ir = (fn_parse_ir)dl_sym(h, "LLVMParseIRInContext");
  if (!create_buf || !parse_ir) return -1;
  void *buf = create_buf(ir, ir_len, "moonllvm.ll");
  if (!buf) return -1;
  return parse_ir(ctx, buf, out_mod, out_err);
}

MOONBIT_FFI_EXPORT
int32_t mlv_probe(moonbit_bytes_t path_b, int32_t *out_ver) {
  (void)out_ver;
  char *path = dup_bytes_cstr(path_b);
  char found[512];
  found[0] = '\0';
  dl_handle_t h = open_llvm(path, found, sizeof(found));
  if (!h) { free(path); return 0; }
  maybe_close(h, path);
  free(path);
  return 1;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t mlv_probe_path(moonbit_bytes_t path_b) {
  char *path = dup_bytes_cstr(path_b);
  char found[512];
  found[0] = '\0';
  dl_handle_t h = open_llvm(path, found, sizeof(found));
  if (!h) { free(path); return moonbit_make_bytes(0, 0); }
  maybe_close(h, path);
  free(path);
  return make_bytes_from_cstr(found);
}

MOONBIT_FFI_EXPORT
int32_t mlv_version_packed(moonbit_bytes_t path_b) {
  typedef void (*fn_ver)(unsigned *, unsigned *, unsigned *);
  char *path = dup_bytes_cstr(path_b);
  char found[512];
  found[0] = '\0';
  dl_handle_t h = open_llvm(path, found, sizeof(found));
  if (!h) { free(path); return 0; }
  unsigned maj = 0, min = 0, pat = 0;
  fn_ver get_ver = (fn_ver)dl_sym(h, "LLVMGetVersion");
  if (get_ver) {
    get_ver(&maj, &min, &pat);
  } else {
    if (strstr(found, "22")) maj = 22;
    else if (strstr(found, "21")) maj = 21;
    else if (strstr(found, "20")) maj = 20;
    else if (strstr(found, "19")) maj = 19;
    else if (strstr(found, "18")) maj = 18;
  }
  maybe_close(h, path);
  free(path);
  return (int32_t)((maj << 16) | (min << 8) | (pat & 0xFF));
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t mlv_verify_ll(moonbit_bytes_t ir_b, moonbit_bytes_t path_b) {
  typedef void *(*fn_ctx_create)(void);
  typedef void (*fn_ctx_dispose)(void *);
  typedef void (*fn_mod_dispose)(void *);
  typedef void (*fn_msg_dispose)(char *);
  typedef int (*fn_verify)(void *, int, char **);
  char *path = dup_bytes_cstr(path_b);
  dl_handle_t h = open_llvm(path, NULL, 0);
  if (!h) { free(path); return make_bytes_from_cstr("UNAVAILABLE"); }
  fn_ctx_create ctx_create = (fn_ctx_create)dl_sym(h, "LLVMContextCreate");
  fn_ctx_dispose ctx_dispose = (fn_ctx_dispose)dl_sym(h, "LLVMContextDispose");
  fn_mod_dispose mod_dispose = (fn_mod_dispose)dl_sym(h, "LLVMDisposeModule");
  fn_msg_dispose msg_dispose = (fn_msg_dispose)dl_sym(h, "LLVMDisposeMessage");
  fn_verify verify = (fn_verify)dl_sym(h, "LLVMVerifyModule");
  if (!ctx_create || !ctx_dispose || !mod_dispose || !msg_dispose || !verify) {
    maybe_close(h, path); free(path); return make_bytes_from_cstr("UNAVAILABLE");
  }
  void *ctx = ctx_create();
  void *mod = NULL;
  char *err = NULL;
  int rc = parse_ir_module(h, ctx, (const char *)ir_b, (size_t)Moonbit_array_length(ir_b), &mod, &err);
  if (rc != 0 || !mod) {
    moonbit_bytes_t out = make_bytes_from_cstr(err ? err : "parse failed");
    if (err) msg_dispose(err);
    ctx_dispose(ctx); maybe_close(h, path); free(path);
    return out;
  }
  if (err) { msg_dispose(err); err = NULL; }
  rc = verify(mod, 2 /* LLVMReturnStatusAction */, &err);
  moonbit_bytes_t out = rc == 0 ? moonbit_make_bytes(0, 0) : make_bytes_from_cstr(err ? err : "verify failed");
  if (err) msg_dispose(err);
  mod_dispose(mod); ctx_dispose(ctx); maybe_close(h, path); free(path);
  return out;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t mlv_write_bc_from_ll(moonbit_bytes_t ir_b, moonbit_bytes_t path_b) {
  typedef void *(*fn_ctx_create)(void);
  typedef void (*fn_ctx_dispose)(void *);
  typedef void (*fn_mod_dispose)(void *);
  typedef void (*fn_msg_dispose)(char *);
  typedef void *(*fn_write_bc)(void *);
  typedef const char *(*fn_buf_start)(void *);
  typedef size_t (*fn_buf_size)(void *);
  typedef void (*fn_buf_dispose)(void *);
  char *path = dup_bytes_cstr(path_b);
  dl_handle_t h = open_llvm(path, NULL, 0);
  if (!h) { free(path); return moonbit_make_bytes(0, 0); }
  fn_ctx_create ctx_create = (fn_ctx_create)dl_sym(h, "LLVMContextCreate");
  fn_ctx_dispose ctx_dispose = (fn_ctx_dispose)dl_sym(h, "LLVMContextDispose");
  fn_mod_dispose mod_dispose = (fn_mod_dispose)dl_sym(h, "LLVMDisposeModule");
  fn_msg_dispose msg_dispose = (fn_msg_dispose)dl_sym(h, "LLVMDisposeMessage");
  fn_write_bc write_bc = (fn_write_bc)dl_sym(h, "LLVMWriteBitcodeToMemoryBuffer");
  fn_buf_start buf_start = (fn_buf_start)dl_sym(h, "LLVMGetBufferStart");
  fn_buf_size buf_size = (fn_buf_size)dl_sym(h, "LLVMGetBufferSize");
  fn_buf_dispose buf_dispose = (fn_buf_dispose)dl_sym(h, "LLVMDisposeMemoryBuffer");
  if (!ctx_create || !write_bc || !buf_start || !buf_size || !buf_dispose) {
    maybe_close(h, path); free(path); return moonbit_make_bytes(0, 0);
  }
  void *ctx = ctx_create();
  void *mod = NULL;
  char *err = NULL;
  if (parse_ir_module(h, ctx, (const char *)ir_b, (size_t)Moonbit_array_length(ir_b), &mod, &err) != 0 || !mod) {
    if (err && msg_dispose) msg_dispose(err);
    ctx_dispose(ctx); maybe_close(h, path); free(path);
    return moonbit_make_bytes(0, 0);
  }
  if (err && msg_dispose) msg_dispose(err);
  void *mb = write_bc(mod);
  moonbit_bytes_t out = mb ? make_bytes_from_mem(buf_start(mb), buf_size(mb)) : moonbit_make_bytes(0, 0);
  if (mb) buf_dispose(mb);
  mod_dispose(mod); ctx_dispose(ctx); maybe_close(h, path); free(path);
  return out;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t mlv_print_from_bc(moonbit_bytes_t bc_b, moonbit_bytes_t path_b) {
  typedef void *(*fn_ctx_create)(void);
  typedef void (*fn_ctx_dispose)(void *);
  typedef void (*fn_mod_dispose)(void *);
  typedef void (*fn_msg_dispose)(char *);
  typedef void *(*fn_membuf)(const char *, size_t, const char *);
  typedef void (*fn_buf_dispose)(void *);
  typedef int (*fn_parse_bc)(void *, void *, void **);
  typedef char *(*fn_print_mod)(void *);
  char *path = dup_bytes_cstr(path_b);
  dl_handle_t h = open_llvm(path, NULL, 0);
  if (!h) { free(path); return moonbit_make_bytes(0, 0); }
  fn_ctx_create ctx_create = (fn_ctx_create)dl_sym(h, "LLVMContextCreate");
  fn_ctx_dispose ctx_dispose = (fn_ctx_dispose)dl_sym(h, "LLVMContextDispose");
  fn_mod_dispose mod_dispose = (fn_mod_dispose)dl_sym(h, "LLVMDisposeModule");
  fn_msg_dispose msg_dispose = (fn_msg_dispose)dl_sym(h, "LLVMDisposeMessage");
  fn_membuf create_buf = (fn_membuf)dl_sym(h, "LLVMCreateMemoryBufferWithMemoryRangeCopy");
  fn_buf_dispose buf_dispose = (fn_buf_dispose)dl_sym(h, "LLVMDisposeMemoryBuffer");
  fn_parse_bc parse_bc = (fn_parse_bc)dl_sym(h, "LLVMParseBitcodeInContext2");
  fn_print_mod print_mod = (fn_print_mod)dl_sym(h, "LLVMPrintModuleToString");
  if (!ctx_create || !create_buf || !parse_bc || !print_mod) {
    maybe_close(h, path); free(path); return moonbit_make_bytes(0, 0);
  }
  void *ctx = ctx_create();
  void *buf = create_buf((const char *)bc_b, (size_t)Moonbit_array_length(bc_b), "moonllvm.bc");
  void *mod = NULL;
  if (!buf || parse_bc(ctx, buf, &mod) != 0 || !mod) {
    if (buf && buf_dispose) buf_dispose(buf);
    ctx_dispose(ctx); maybe_close(h, path); free(path);
    return moonbit_make_bytes(0, 0);
  }
  if (buf_dispose) buf_dispose(buf);
  char *txt = print_mod(mod);
  moonbit_bytes_t out = make_bytes_from_cstr(txt);
  if (txt && msg_dispose) msg_dispose(txt);
  mod_dispose(mod); ctx_dispose(ctx); maybe_close(h, path); free(path);
  return out;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t mlv_run_passes(
  moonbit_bytes_t ir_b,
  moonbit_bytes_t passes_b,
  moonbit_bytes_t triple_b,
  int32_t verify_each,
  int32_t loop_vec,
  int32_t slp_vec,
  int32_t unroll,
  moonbit_bytes_t path_b
) {
  typedef void *(*fn_ctx_create)(void);
  typedef void (*fn_ctx_dispose)(void *);
  typedef void (*fn_mod_dispose)(void *);
  typedef void (*fn_msg_dispose)(char *);
  typedef char *(*fn_print_mod)(void *);
  typedef char *(*fn_def_triple)(void);
  typedef int (*fn_get_tgt)(const char *, void **, char **);
  typedef void *(*fn_create_tm)(void *, const char *, const char *, const char *, int, int, int);
  typedef void (*fn_dispose_tm)(void *);
  typedef void *(*fn_pb_opts)(void);
  typedef void (*fn_pb_dispose)(void *);
  typedef void (*fn_pb_flag)(void *, int);
  typedef void *(*fn_run_passes)(void *, const char *, void *, void *);
  typedef char *(*fn_err_msg)(void *);
  typedef void (*fn_err_dispose)(char *);

  char *path = dup_bytes_cstr(path_b);
  dl_handle_t h = open_llvm(path, NULL, 0);
  if (!h) { free(path); return make_bytes_from_cstr("ERR:UNAVAILABLE"); }
  init_targets(h);
  fn_ctx_create ctx_create = (fn_ctx_create)dl_sym(h, "LLVMContextCreate");
  fn_ctx_dispose ctx_dispose = (fn_ctx_dispose)dl_sym(h, "LLVMContextDispose");
  fn_mod_dispose mod_dispose = (fn_mod_dispose)dl_sym(h, "LLVMDisposeModule");
  fn_msg_dispose msg_dispose = (fn_msg_dispose)dl_sym(h, "LLVMDisposeMessage");
  fn_print_mod print_mod = (fn_print_mod)dl_sym(h, "LLVMPrintModuleToString");
  fn_def_triple def_triple = (fn_def_triple)dl_sym(h, "LLVMGetDefaultTargetTriple");
  fn_get_tgt get_tgt = (fn_get_tgt)dl_sym(h, "LLVMGetTargetFromTriple");
  fn_create_tm create_tm = (fn_create_tm)dl_sym(h, "LLVMCreateTargetMachine");
  fn_dispose_tm dispose_tm = (fn_dispose_tm)dl_sym(h, "LLVMDisposeTargetMachine");
  fn_pb_opts pb_opts = (fn_pb_opts)dl_sym(h, "LLVMCreatePassBuilderOptions");
  fn_pb_dispose pb_dispose = (fn_pb_dispose)dl_sym(h, "LLVMDisposePassBuilderOptions");
  fn_pb_flag set_verify = (fn_pb_flag)dl_sym(h, "LLVMPassBuilderOptionsSetVerifyEach");
  fn_pb_flag set_lv = (fn_pb_flag)dl_sym(h, "LLVMPassBuilderOptionsSetLoopVectorization");
  fn_pb_flag set_slp = (fn_pb_flag)dl_sym(h, "LLVMPassBuilderOptionsSetSLPVectorization");
  fn_pb_flag set_unroll = (fn_pb_flag)dl_sym(h, "LLVMPassBuilderOptionsSetLoopUnrolling");
  fn_run_passes run_p = (fn_run_passes)dl_sym(h, "LLVMRunPasses");
  fn_err_msg get_err = (fn_err_msg)dl_sym(h, "LLVMGetErrorMessage");
  fn_err_dispose disp_err = (fn_err_dispose)dl_sym(h, "LLVMDisposeErrorMessage");

  if (!ctx_create || !pb_opts || !run_p || !print_mod) {
    maybe_close(h, path); free(path); return make_bytes_from_cstr("ERR:MISSING_SYM");
  }
  char *passes = dup_bytes_cstr(passes_b);
  char *triple = dup_bytes_cstr(triple_b);
  void *ctx = ctx_create();
  void *mod = NULL;
  char *err = NULL;
  if (parse_ir_module(h, ctx, (const char *)ir_b, (size_t)Moonbit_array_length(ir_b), &mod, &err) != 0 || !mod) {
    char msgbuf[512];
    snprintf(msgbuf, sizeof(msgbuf), "ERR:%s", err ? err : "parse failed");
    if (err && msg_dispose) msg_dispose(err);
    free(passes); free(triple); ctx_dispose(ctx); maybe_close(h, path); free(path);
    return make_bytes_from_cstr(msgbuf);
  }
  if (err && msg_dispose) { msg_dispose(err); err = NULL; }
  void *tm = NULL;
  char *auto_triple = NULL;
  const char *use_triple = triple[0] ? triple : (def_triple ? (auto_triple = def_triple()) : "");
  if (use_triple && use_triple[0] && get_tgt && create_tm) {
    void *tgt = NULL;
    if (get_tgt(use_triple, &tgt, &err) == 0 && tgt) {
      tm = create_tm(tgt, use_triple, "generic", "", 2, 0, 0);
    }
    if (err && msg_dispose) { msg_dispose(err); err = NULL; }
  }
  void *opts = pb_opts();
  if (set_verify) set_verify(opts, verify_each ? 1 : 0);
  if (set_lv) set_lv(opts, loop_vec ? 1 : 0);
  if (set_slp) set_slp(opts, slp_vec ? 1 : 0);
  if (set_unroll) set_unroll(opts, unroll ? 1 : 0);
  void *lerr = run_p(mod, passes, tm, opts);
  moonbit_bytes_t out;
  if (lerr) {
    char *em = get_err ? get_err(lerr) : "LLVMRunPasses failed";
    char msgbuf[512];
    snprintf(msgbuf, sizeof(msgbuf), "ERR:%s", em);
    out = make_bytes_from_cstr(msgbuf);
    if (get_err && disp_err) disp_err(em);
  } else {
    char *txt = print_mod(mod);
    out = make_bytes_from_cstr(txt);
    if (txt && msg_dispose) msg_dispose(txt);
  }
  if (pb_dispose) pb_dispose(opts);
  if (tm && dispose_tm) dispose_tm(tm);
  if (auto_triple && msg_dispose) msg_dispose(auto_triple);
  free(passes); free(triple); mod_dispose(mod); ctx_dispose(ctx); maybe_close(h, path); free(path);
  return out;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t mlv_host_str(int32_t kind, moonbit_bytes_t path_b) {
  typedef char *(*fn_s)(void);
  typedef void (*fn_msg_dispose)(char *);
  char *path = dup_bytes_cstr(path_b);
  dl_handle_t h = open_llvm(path, NULL, 0);
  if (!h) { free(path); return moonbit_make_bytes(0, 0); }
  const char *sym = kind == 0 ? "LLVMGetDefaultTargetTriple"
                  : kind == 1 ? "LLVMGetHostCPUName"
                              : "LLVMGetHostCPUFeatures";
  fn_s fn = (fn_s)dl_sym(h, sym);
  fn_msg_dispose disp = (fn_msg_dispose)dl_sym(h, "LLVMDisposeMessage");
  if (!fn) { maybe_close(h, path); free(path); return moonbit_make_bytes(0, 0); }
  char *s = fn();
  moonbit_bytes_t out = make_bytes_from_cstr(s);
  if (s && disp) disp(s);
  maybe_close(h, path); free(path);
  return out;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t mlv_emit_target(
  moonbit_bytes_t ir_b,
  moonbit_bytes_t triple_b,
  moonbit_bytes_t cpu_b,
  moonbit_bytes_t feat_b,
  int32_t opt_level,
  int32_t reloc,
  int32_t code_model,
  int32_t emit_kind,
  moonbit_bytes_t path_b
) {
  typedef void *(*fn_ctx_create)(void);
  typedef void (*fn_ctx_dispose)(void *);
  typedef void (*fn_mod_dispose)(void *);
  typedef void (*fn_msg_dispose)(char *);
  typedef int (*fn_get_tgt)(const char *, void **, char **);
  typedef void *(*fn_create_tm)(void *, const char *, const char *, const char *, int, int, int);
  typedef void (*fn_dispose_tm)(void *);
  typedef int (*fn_emit)(void *, void *, int, char **, void **);
  typedef const char *(*fn_buf_start)(void *);
  typedef size_t (*fn_buf_size)(void *);
  typedef void (*fn_buf_dispose)(void *);

  char *path = dup_bytes_cstr(path_b);
  dl_handle_t h = open_llvm(path, NULL, 0);
  if (!h) { free(path); return moonbit_make_bytes(0, 0); }
  init_targets(h);
  fn_ctx_create ctx_create = (fn_ctx_create)dl_sym(h, "LLVMContextCreate");
  fn_ctx_dispose ctx_dispose = (fn_ctx_dispose)dl_sym(h, "LLVMContextDispose");
  fn_mod_dispose mod_dispose = (fn_mod_dispose)dl_sym(h, "LLVMDisposeModule");
  fn_msg_dispose msg_dispose = (fn_msg_dispose)dl_sym(h, "LLVMDisposeMessage");
  fn_get_tgt get_tgt = (fn_get_tgt)dl_sym(h, "LLVMGetTargetFromTriple");
  fn_create_tm create_tm = (fn_create_tm)dl_sym(h, "LLVMCreateTargetMachine");
  fn_dispose_tm dispose_tm = (fn_dispose_tm)dl_sym(h, "LLVMDisposeTargetMachine");
  fn_emit emit = (fn_emit)dl_sym(h, "LLVMTargetMachineEmitToMemoryBuffer");
  fn_buf_start buf_start = (fn_buf_start)dl_sym(h, "LLVMGetBufferStart");
  fn_buf_size buf_size = (fn_buf_size)dl_sym(h, "LLVMGetBufferSize");
  fn_buf_dispose buf_dispose = (fn_buf_dispose)dl_sym(h, "LLVMDisposeMemoryBuffer");
  if (!ctx_create || !get_tgt || !create_tm || !emit || !buf_start || !buf_size || !buf_dispose) {
    maybe_close(h, path); free(path); return moonbit_make_bytes(0, 0);
  }
  char *triple = dup_bytes_cstr(triple_b);
  char *cpu = dup_bytes_cstr(cpu_b);
  char *feat = dup_bytes_cstr(feat_b);
  void *ctx = ctx_create();
  void *mod = NULL;
  char *err = NULL;
  if (parse_ir_module(h, ctx, (const char *)ir_b, (size_t)Moonbit_array_length(ir_b), &mod, &err) != 0 || !mod) {
    if (err && msg_dispose) msg_dispose(err);
    free(triple); free(cpu); free(feat); ctx_dispose(ctx); maybe_close(h, path); free(path);
    return moonbit_make_bytes(0, 0);
  }
  if (err && msg_dispose) { msg_dispose(err); err = NULL; }
  void *tgt = NULL;
  if (get_tgt(triple, &tgt, &err) != 0 || !tgt) {
    if (err && msg_dispose) msg_dispose(err);
    mod_dispose(mod); free(triple); free(cpu); free(feat); ctx_dispose(ctx); maybe_close(h, path); free(path);
    return moonbit_make_bytes(0, 0);
  }
  void *tm = create_tm(tgt, triple, cpu, feat, opt_level, reloc, code_model);
  void *mb = NULL;
  moonbit_bytes_t out = moonbit_make_bytes(0, 0);
  if (tm && emit(tm, mod, emit_kind, &err, &mb) == 0 && mb) {
    out = make_bytes_from_mem(buf_start(mb), buf_size(mb));
    buf_dispose(mb);
  }
  if (err && msg_dispose) msg_dispose(err);
  if (tm && dispose_tm) dispose_tm(tm);
  mod_dispose(mod); free(triple); free(cpu); free(feat); ctx_dispose(ctx); maybe_close(h, path); free(path);
  return out;
}

MOONBIT_FFI_EXPORT
moonbit_bytes_t mlv_disasm(
  moonbit_bytes_t code_b,
  moonbit_bytes_t triple_b,
  moonbit_bytes_t cpu_b,
  moonbit_bytes_t feat_b,
  uint64_t pc,
  moonbit_bytes_t path_b
) {
  typedef void *(*fn_create_f)(const char *, const char *, const char *, void *, int, void *, void *);
  typedef void *(*fn_create)(const char *, void *, int, void *, void *);
  typedef void (*fn_dispose)(void *);
  typedef size_t (*fn_inst)(void *, uint8_t *, uint64_t, uint64_t, char *, size_t);

  char *path = dup_bytes_cstr(path_b);
  dl_handle_t h = open_llvm(path, NULL, 0);
  if (!h) { free(path); return moonbit_make_bytes(0, 0); }
  init_targets(h);
  fn_create_f create_f = (fn_create_f)dl_sym(h, "LLVMCreateDisasmCPUFeatures");
  fn_create create = (fn_create)dl_sym(h, "LLVMCreateDisasm");
  fn_dispose dispose = (fn_dispose)dl_sym(h, "LLVMDisasmDispose");
  fn_inst dis_inst = (fn_inst)dl_sym(h, "LLVMDisasmInstruction");
  if ((!create_f && !create) || !dispose || !dis_inst) {
    maybe_close(h, path); free(path); return moonbit_make_bytes(0, 0);
  }
  char *triple = dup_bytes_cstr(triple_b);
  char *cpu = dup_bytes_cstr(cpu_b);
  char *feat = dup_bytes_cstr(feat_b);
  void *dc = create_f ? create_f(triple, cpu, feat, NULL, 0, NULL, NULL)
                      : create(triple, NULL, 0, NULL, NULL);
  if (!dc) {
    free(triple); free(cpu); free(feat); maybe_close(h, path); free(path);
    return moonbit_make_bytes(0, 0);
  }
  size_t len = (size_t)Moonbit_array_length(code_b);
  size_t cap = len * 64 + 128;
  char *buf = (char *)malloc(cap);
  size_t used = 0;
  size_t off = 0;
  char inst_txt[256];
  while (off < len && used + 300 < cap) {
    inst_txt[0] = '\0';
    size_t sz = dis_inst(dc, (uint8_t *)code_b + off, (uint64_t)(len - off), pc + off, inst_txt, sizeof(inst_txt));
    if (sz == 0) break;
    int n = snprintf(buf + used, cap - used, "%llu\t%zu\t%s\n", (unsigned long long)(pc + off), sz, inst_txt);
    if (n > 0) used += (size_t)n;
    off += sz;
  }
  moonbit_bytes_t out = make_bytes_from_mem(buf, used);
  free(buf); dispose(dc); free(triple); free(cpu); free(feat); maybe_close(h, path); free(path);
  return out;
}

/* ---------- ORC v2 LLJIT ---------- */

typedef struct {
  dl_handle_t h;
  int owns_handle;
  void *jit;
} mlv_jit_t;

typedef struct {
  uint64_t address;
  uint8_t flags;
  uint8_t target_flags;
} mlv_jiteval_sym_t;

typedef struct {
  void *name;
  mlv_jiteval_sym_t sym;
} mlv_csym_pair_t;

static int64_t mlv_host_add_impl(int64_t a, int64_t b) { return a + b; }

MOONBIT_FFI_EXPORT
uint64_t mlv_host_add_addr(void) {
  return (uint64_t)(uintptr_t)&mlv_host_add_impl;
}

MOONBIT_FFI_EXPORT
uint64_t mlv_jit_create(moonbit_bytes_t path_b) {
  typedef void *(*fn_create_lljit)(void **, void *);
  char *path = dup_bytes_cstr(path_b);
  dl_handle_t h = open_llvm(path, NULL, 0);
  if (!h) { free(path); return 0; }
  init_targets(h);
  fn_create_lljit create_jit = (fn_create_lljit)dl_sym(h, "LLVMOrcCreateLLJIT");
  if (!create_jit) { maybe_close(h, path); free(path); return 0; }
  void *jit = NULL;
  void *err = create_jit(&jit, NULL);
  if (err || !jit) { maybe_close(h, path); free(path); return 0; }
  mlv_jit_t *st = (mlv_jit_t *)malloc(sizeof(mlv_jit_t));
  st->h = h;
  st->owns_handle = (path && path[0] != '\0') ? 1 : 0;
  st->jit = jit;
  free(path);
  return (uint64_t)(uintptr_t)st;
}

MOONBIT_FFI_EXPORT
int32_t mlv_jit_add_ir(uint64_t handle, moonbit_bytes_t ir_b) {
  typedef void *(*fn_ctx_create)(void);
  typedef void (*fn_ctx_dispose)(void *);
  typedef void *(*fn_ts_ctx_from)(void *);
  typedef void *(*fn_ts_ctx)(void);
  typedef void (*fn_ts_ctx_dispose)(void *);
  typedef void *(*fn_ts_ctx_get)(void *);
  typedef void *(*fn_ts_mod)(void *, void *);
  typedef void *(*fn_main_jd)(void *);
  typedef void *(*fn_add_mod)(void *, void *, void *);
  typedef void (*fn_msg_dispose)(char *);
  if (!handle) return -1;
  mlv_jit_t *st = (mlv_jit_t *)(uintptr_t)handle;
  fn_ctx_create ctx_create = (fn_ctx_create)dl_sym(st->h, "LLVMContextCreate");
  fn_ctx_dispose ctx_disp = (fn_ctx_dispose)dl_sym(st->h, "LLVMContextDispose");
  fn_ts_ctx_from ts_ctx_from = (fn_ts_ctx_from)dl_sym(st->h, "LLVMOrcCreateNewThreadSafeContextFromLLVMContext");
  fn_ts_ctx ts_ctx = (fn_ts_ctx)dl_sym(st->h, "LLVMOrcCreateNewThreadSafeContext");
  fn_ts_ctx_dispose ts_ctx_disp = (fn_ts_ctx_dispose)dl_sym(st->h, "LLVMOrcDisposeThreadSafeContext");
  fn_ts_ctx_get ts_ctx_get = (fn_ts_ctx_get)dl_sym(st->h, "LLVMOrcThreadSafeContextGetContext");
  fn_ts_mod ts_mod = (fn_ts_mod)dl_sym(st->h, "LLVMOrcCreateNewThreadSafeModule");
  fn_main_jd main_jd = (fn_main_jd)dl_sym(st->h, "LLVMOrcLLJITGetMainJITDylib");
  fn_add_mod add_mod = (fn_add_mod)dl_sym(st->h, "LLVMOrcLLJITAddLLVMIRModule");
  fn_msg_dispose msg_disp = (fn_msg_dispose)dl_sym(st->h, "LLVMDisposeMessage");
  if (!ts_mod || !main_jd || !add_mod) return -2;
  void *tctx = NULL;
  void *ctx = NULL;
  if (ts_ctx_from && ctx_create) {
    ctx = ctx_create();
    tctx = ts_ctx_from(ctx);
  } else if (ts_ctx && ts_ctx_get) {
    tctx = ts_ctx();
    ctx = ts_ctx_get(tctx);
  } else {
    return -2;
  }
  void *mod = NULL;
  char *err = NULL;
  if (parse_ir_module(st->h, ctx, (const char *)ir_b, (size_t)Moonbit_array_length(ir_b), &mod, &err) != 0 || !mod) {
    if (err && msg_disp) msg_disp(err);
    if (ts_ctx_disp) ts_ctx_disp(tctx);
    else if (ctx_disp && ctx && ts_ctx_from) ctx_disp(ctx);
    return -3;
  }
  if (err && msg_disp) msg_disp(err);
  void *tsm = ts_mod(mod, tctx);
  if (ts_ctx_disp) ts_ctx_disp(tctx);
  void *jd = main_jd(st->jit);
  void *lerr = add_mod(st->jit, jd, tsm);
  return lerr ? -4 : 0;
}

MOONBIT_FFI_EXPORT
int32_t mlv_jit_define_abs(uint64_t handle, moonbit_bytes_t name_b, uint64_t addr) {
  typedef void *(*fn_main_jd)(void *);
  typedef void *(*fn_mangle)(void *, const char *);
  typedef void *(*fn_abs_syms)(mlv_csym_pair_t *, size_t);
  typedef void *(*fn_jd_define)(void *, void *);
  if (!handle) return -1;
  mlv_jit_t *st = (mlv_jit_t *)(uintptr_t)handle;
  fn_main_jd main_jd = (fn_main_jd)dl_sym(st->h, "LLVMOrcLLJITGetMainJITDylib");
  fn_mangle mangle = (fn_mangle)dl_sym(st->h, "LLVMOrcLLJITMangleAndIntern");
  fn_abs_syms abs_syms = (fn_abs_syms)dl_sym(st->h, "LLVMOrcAbsoluteSymbols");
  fn_jd_define jd_define = (fn_jd_define)dl_sym(st->h, "LLVMOrcJITDylibDefine");
  if (!main_jd || !mangle || !abs_syms || !jd_define) return -2;
  char *name = dup_bytes_cstr(name_b);
  mlv_csym_pair_t pair;
  pair.name = mangle(st->jit, name);
  pair.sym.address = addr;
  pair.sym.flags = 1 /* LLVMJITSymbolGenericFlagsExported */;
  pair.sym.target_flags = 0;
  void *mu = abs_syms(&pair, 1);
  void *err = jd_define(main_jd(st->jit), mu);
  free(name);
  return err ? -3 : 0;
}

MOONBIT_FFI_EXPORT
uint64_t mlv_jit_lookup(uint64_t handle, moonbit_bytes_t name_b) {
  typedef void *(*fn_lookup)(void *, uint64_t *, const char *);
  if (!handle) return 0;
  mlv_jit_t *st = (mlv_jit_t *)(uintptr_t)handle;
  fn_lookup lookup = (fn_lookup)dl_sym(st->h, "LLVMOrcLLJITLookup");
  if (!lookup) return 0;
  char *name = dup_bytes_cstr(name_b);
  uint64_t addr = 0;
  void *err = lookup(st->jit, &addr, name);
  free(name);
  return err ? 0 : addr;
}

MOONBIT_FFI_EXPORT
int64_t mlv_jit_call_i64_0(uint64_t addr) {
  if (!addr) return 0;
  return ((int64_t (*)(void))(uintptr_t)addr)();
}

MOONBIT_FFI_EXPORT
int64_t mlv_jit_call_i64_1(uint64_t addr, int64_t a) {
  if (!addr) return 0;
  return ((int64_t (*)(int64_t))(uintptr_t)addr)(a);
}

MOONBIT_FFI_EXPORT
int64_t mlv_jit_call_i64_2(uint64_t addr, int64_t a, int64_t b) {
  if (!addr) return 0;
  return ((int64_t (*)(int64_t, int64_t))(uintptr_t)addr)(a, b);
}

MOONBIT_FFI_EXPORT
int32_t mlv_jit_call_i32_2(uint64_t addr, int32_t a, int32_t b) {
  if (!addr) return 0;
  return ((int32_t (*)(int32_t, int32_t))(uintptr_t)addr)(a, b);
}

MOONBIT_FFI_EXPORT
void mlv_jit_dispose(uint64_t handle) {
  typedef void *(*fn_dispose)(void *);
  if (!handle) return;
  mlv_jit_t *st = (mlv_jit_t *)(uintptr_t)handle;
  fn_dispose dispose = (fn_dispose)dl_sym(st->h, "LLVMOrcDisposeLLJIT");
  if (dispose && st->jit) dispose(st->jit);
  if (st->owns_handle) dl_close_lib(st->h);
  free(st);
}
