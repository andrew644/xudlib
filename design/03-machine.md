# xudlib design · §3 The machine we measured (2026-11-28)

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§3**.

## 3. The machine we measured (2026-11-28)

Everything in this table was run, not assumed. It constrains §8, §13 and §16.

| Component | What this box has | What it means for xudlib |
|---|---|---|
| `duxc` (debug, repo HEAD) | M8: cinterop, `dux test`, `dux fmt`, `dux cimports`, `dux lsp`, `dux.mod [deps]`/`[cdeps]`, `--target` | the toolchain is a real dependency, not a hope |
| `~/bin/duxc` (on `PATH`) | a stale M5-era build (`test`/`fmt`/`lsp`/`cimports` absent) | **use the repo build**; `ADMIN.md` asks for the reinstall |
| `#[c_include("vulkan/vulkan.h")]` | 8 787 declarations cross, 1 812 skipped, ~1.2 s to compile a program | Vulkan is reachable from Dux today |
| Creating an instance from Dux | **runs**: `vkCreateInstance=0`, `enumerate=0 devices=1`, `device=llvmpipe (LLVM 23.1.5, 256 bits) type=4 api=4211042` | the M1 milestone is a spelling exercise, not a feasibility question — §8.2b records the spellings that work |
| Function-pointer typedefs | **all 1 812 skipped**; `vkGetInstanceProcAddr`/`vkGetDeviceProcAddr` do not cross | no proc-address loading, no C callbacks → §15 L-3 |
| C unions | "unions are still waiting"; `VkClearColorValue`, `VkClearValue`, and therefore **`VkRenderingAttachmentInfo` do not cross** | blocks clearing an attachment → §15 L-2 |
| Bitwise operators | `\|`, `&`, `^`, `<<`, `>>`, `~` **are in the language** since 2026-11-29 (duxlang D30) — they bind tighter than the comparisons, and a shift keeps the width of what it steps | `VkImageUsageFlags` is `A \| B` — §15 L-1, delivered |
| C callbacks into Dux | fn-pointer values cannot be cast to/from `rawptr`, and a C function taking a callback does not cross at all (a 6-line repro in Appendix A) | the debug messenger, GLFW callbacks, cgltf's allocator and audio streaming are blocked **today** and are M0's L-3, per R2 |
| Record layout | a Dux record filled by a C `static inline` at C offsets read back field-for-field (`c size=40 off_d=16 off_e=24` → identical) | Dux records are C-layout today: byte blobs to the GPU are safe; `#[repr(C)]` is hygiene, not a blocker |
| `duxc test` | `#[test]` + `assert`, one process per test, leak report in the verdict | the test strategy in §13 is the harness as it ships |
| `[deps]` + `import "xud/game"` | a game in one directory compiled and ran against an engine in another (`1280x720 len_sq=9`) | §5's layout is verified, not sketched |
| `std/` | `prelude`, `c`, `fmt`, `math`, `mem`, `strings`. `math` is `sqrtf`; there is no `fs`, no `threads`, no `time` | the engine writes its own math, file and thread plumbing (§6, §9.5, §8.14) |
| `$DUX_STDLIB` | not needed: `duxc` carries `std/` in the binary (duxlang D33). When it is set it must name the **tree that holds `std/`** (`…/duxlang`), not `…/duxlang/std`, and it answers before the built-in copy | nothing, in any shell or CI job |
| Vulkan runtime | loader 1.4.350; ICDs for the whole Mesa family; the reachable device is **`llvmpipe (LLVM 23.1.5, 256 bits)`, a CPU device, apiVersion 1.4** | headless GPU tests work today; perf numbers on this box measure nothing about real hardware |
| Validation | `VK_LAYER_KHRONOS_validation` installed | on by default in debug (§8.15) |
| Shader tools | `glslangValidator`, `spirv-val` present; no `glslc`, no `spirv-cross`, no `dxc` | GLSL 450 → SPIR-V with `glslangValidator -V`, validated in CI (§8.11) |
| Windowing | `glfw3` 3.4.0 (headers + pkg-config) **imports and runs from Dux** (`glfw 3.4.0`); `sdl3`/`sdl2-compat` also present | GLFW is the v1 platform layer (§7); the seam is kept so SDL3 can replace it |
| Display server | none in this session (`DISPLAY`/`WAYLAND_DISPLAY` unset, `XDG_SESSION_TYPE=tty`) | automated tests must be windowless; `ADMIN.md` asks for a session for the interactive examples |
| Single-header C libs | `stb_image.h` v2.30, `stb_image_write.h` v1.16, `stb_truetype.h` v1.26 under `/usr/include/stb/` (installed 2026-12-24, so a program writes `include: "stb/stb_image.h"`); **no `cgltf.h`, no `volk.h`, no `vk_mem_alloc.h`, no `spirv_reflect.h`, no `miniaudio.h` on the system path** | R3: `cgltf` is vendored at `src/native/cgltf.h` (v1.15) and `miniaudio` joins it for M9 (§9.1); `volk` and VMA are unusable regardless (L-3 aside, VMA is C++) |

---

