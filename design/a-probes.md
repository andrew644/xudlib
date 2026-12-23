# xudlib design · Appendix A — the probes behind §3 and §15

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **App. A**.

## Appendix A — the probes behind §3 and §15

Every row was run on this box with `DUX_STDLIB=/home/andrew/repos/duxlang` and
`~/repos/duxlang/target/debug/duxc` (the `PATH` `duxc` is a stale M5 build — `ADMIN.md`).

The words for memory have been renamed in duxlang since these rows ran (D55): `make(T)` is what
`new(T)` was, `makes(T, n)` what `make(T, n)` was, and `free` what `del` was. The quotations below
are left in the words the compiler used at the time.

| Probe | Result |
|---|---|
| `v6/v7/v8.dux` — instance probe | `vkCreateInstance=0`, `enumerate=0 devices=1`, `device=llvmpipe (LLVM 23.1.5, 256 bits) type=4 api=4211042`; the six spellings it took are in §8.2b, and the handle/macro gaps it hit are L-13 |
| `new(vk.VkInstance)`, `make(vk.VkPhysicalDevice, 1)`, `make(Option<rawptr>, 1)`, `vk.VK_API_VERSION_1_3` | `` `new` wants a type to allocate, and this is a value`` ×2, `expected an expression, found ','`, and `'vk' is not declared in this scope` — **L-13** |
| `Some(pa as rawptr)` into a `const VkApplicationInfo *` field; `Some(&props.deviceName[0])` + `std/c.to_string` | both compile and print the expected values — §8.2b |
| `cimports` on `#[c_include("vulkan/vulkan.h")]` | 8 787 crossed, 1 812 skipped; reasons: 1 238 "typedef's target has no Dux shape", 349 "variable belongs to one translation unit", 116 "record body stays behind: a field does not cross", 74 "macro does not fold to a constant", 18 "macro body is more than an expression", **15 "unions are still waiting"**, 2 "signature has no Dux spelling"; `VkClearValue`, `VkRenderingAttachmentInfo`, `PFN_vkVoidFunction`, `vkGetInstanceProcAddr` all in the skipped set |
| `vk.dux` instance create/enumerate/destroy against llvmpipe | runs; the device is `llvmpipe (LLVM 23.1.5, 256 bits)` |
| `glfw.dux` `glfwGetCurrentVersion` | prints `3.4.0` — GLFW crosses and runs from Dux |
| record layout vs C (`probe.h`, `static inline` `sizeof`/`_Alignof`/offset) | Dux `[f32; 16]` record: `size=64 align=4`, field order and offsets identical to C |
| struct field `flags: u32`, `x := a \| b` | was `E0008: this statement must be ended before '\|'` — **L-1**; re-run 2026-11-29 both forms print, pinned in `duxlang` by `tests/e2e/bitwise.dux` and by the example |
| `T { flags: (1 << 3) }` | was `E0005: expected an expression, found '<'` — **L-1**; re-run 2026-11-29 the field takes the shift (`example/bitwise.dux` prints `plain usage=8`) |
| `const A: [u32; 3] = &[1, 2, 3]` | `E0201: expected '[u32]', found '[]i32'` — **L-5** |
| top-level `global G: [u32; 3] = &[..]` | parse failure that misreports the *next* line — **L-5** (+ a diagnostic bug) |
| struct field `m: [f32; 4] = [1.0, 2.0, 3.0, 4.0]`, `t.m[2]` | prints `3` — fixed arrays **inside records** work; it is `const`/`global` at file scope that do not |
| SPIR-V through a generated C header (`static const uint32_t[]` + `static inline` accessor) | `magic=119734787 word1=65536 word3=3735928559 words=4` — §8.11 option 3 works today |
| `ls ~/repos/duxlang/std` | `c.dux fmt.dux math.dux mem.dux prelude.dux strings.dux` — no `fs`, no `time`, no `threads`; `std/math` is `#[link(name = "m")] extern "C" { fn sqrtf(x: f32) -> f32 }`, i.e. the engine writes its own math either way (**L-8**) |
| `pub fn helper() {}` | `E0005: expected \`fn\`, \`const\`, \`global\`, \`struct\`, \`enum\` or \`impl\` at top level, found identifier` — **L-4** |
| `v := inner()?` in a `Result` function | returns 42 — `?` exists; with a mismatched error type it is `E0201: '?' hands back an error of type 'A', but this function returns 'B'` — **L-11** |
| `fread(&buf[0] as rawptr, …)` | `E0200: a '*rawptr' does not fit a 'rawptr'`; bound as `p := &buf[0]`, then `p as rawptr` — works, and read a 382-byte file (**L-9**, §9.5) |
| `slice.data` / `ptr.offset(2)` / `*(p + 2)` | `E0007` / `E0007` / reads the right element — **L-9** |
| `println!("x")`, anywhere | `E0008: this statement must be ended before '!'` — Dux has no macro-call form, so `!` is not a call; the same diagnostic costume `x \| y` wears in L-1. **This is the single most misleading message in the build**: it says "add a semicolon" about a construct that does not exist — **L-10** |
| `&x as T` | parses as `&(x as T)`; bind the pointer, then cast — **L-9** |
| `$"flag={}", true` | prints `flag=true` (an earlier probe of mine mistook the *plain-string* form's error for a `bool` gap — corrected here) — **L-10** |
| `println($"{}", 42)` vs `println("{}", 42)` | the first prints, the second is `E0007` (holes on a *plain* string are M-later); a `match` cannot sit inside an interpolation hole — **L-10** |
| `[deps]` + `import "pkg/sub"` from another directory | compiles and runs — §5's layout verified |
| `glslangValidator -V`, `spirv-val` | present and working; no `glslc`, `spirv-cross`, `dxc` |
| `vulkaninfo --summary` | loader 1.4.350; one device, `llvmpipe`; validation layer JSON present |

