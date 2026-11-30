# xudlib design · §16 Milestones

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§16**.

## 16. Milestones

Each milestone ends with something a person can run and a test that proves it. R2 puts the language
work first, so **M0 happens in `~/repos/duxlang`** and every engine milestone after it is written
against a compiler that already has what it needs — no shim milestones, no "land when L-x does".

R4 changes the shape of every row: a milestone is not done when the code works, it is done when the
code works **and** both doors it touched are documented, because door 2 is public from the first
commit. That is the `doccheck` line in §13.1, not a review-time promise.

| # | Where | Milestone | Ships | Needs from M0 | Proof |
|---|---|---|---|---|---|
| **M0** | `~/repos/duxlang` | **The language floor** | ~~L-1 bitwise ops; L-2 C unions in the importer; L-3 fn-pointer typedefs + `fn ↔ rawptr`; L-4 `pub`; L-5 `const`/`global` arrays; L-6 `#[repr(C)]`/`#[align]`; L-8 `std/fs`, `std/time`, `std/threads`; L-9 `.data`/`.offset` + the `&x as T` precedence fix; L-10 the plain-string hole + the misleading-operator diagnostics; L-11 `?` error coercion via `impl From`; L-13 handle typedefs as types~~ **done 2026-11-29** | — | duxlang's own suite gains a test per item, and the three probes in Appendix A compile and run: `v8.dux` building flags with `\|` (`duxlang/tests/e2e/c_flags.dux`), a `VkClearValue` written from Dux (`c_union.dux`), a messenger callback installed from Dux (`c_callbacks.dux`) |
| **M1** | xudlib | Skeleton that builds | `dux.mod`, the §5 tree, `xud/math` + its tests, `shaders/build.sh` emitting the **Dux** SPIR-V table, CI running the §13.1 gate | ~~L-5~~ | `duxc test` green; `spirv-val` passes; `xud/math` layouts match C — **green since `e724a85`** |
| **M2** | xudlib | A device, a target, a triangle | `src/vk/{fns,instance,device,cmd,alloc}.dux`, loaded entry-point tables, one offscreen target, one draw, readback to PNG; **`xud/gfx` documented as published API** — **done 2026-11-30**, the reference being [docs/api/gfx.md](../docs/api/gfx.md) | L-1, L-2, L-3 | `tests/render/case_triangle.dux`: centre pixel red, corner the clear colour, validation count 0 — **the frame green since `90fed7c`, ring 4 since `b554f2f`** |
| **M3** | xudlib | Window and swapchain | GLFW platform, surface, swapchain, resize, `should_close`, the §4.2 frame loop, `xud/input` states | L-3 (GLFW callbacks, debug messenger) | `examples/hello_window.dux`; the headless variant proves the same path minus the surface |
| **M4** | xudlib | Door 1 exists | `xud/game`, `xud/shapes`, `xud/camera`, depth, MSAA, the frame arena, the overlay; door-2 pass/target/buffer handles with their docs | L-4 (`pub`), L-6, L-9, L-10, L-11 | **§1's anchor sample compiles and runs unchanged**; `case_cull.dux` green; `doccheck` passes |
| **M5** | xudlib | Materials, lights, shadows | PBR + unlit, 1 directional + 64 point + 16 spot (R5), the **light-cull compute pass**, 2-cascade CSM, HDR target, tonemap; `xud/material`, `xud/light` | — | `case_shadow.dux`; `case_light_cull.dux` (a light behind the camera is absent from its cluster); `examples/models_lighting.dux` |
| **M6** | xudlib | Assets | vendored `cgltf` + system `stb_image`, the asset cache, `model.load`, textures with mips, the pipeline-cache blob | L-8 (`std/fs`) | `examples/hello_model.dux`, `hello_textured_model.dux`; the `gltf` fixtures green |
| **M7** | xudlib | Skinning and animation | joints in a storage buffer, skinning VS, linear/step/cubic animation | — | a `hello_model` variant whose vertex moves between frames, asserted by pixel diff |
| **M8** | xudlib | Post chain, text, the escape hatch | bloom, FXAA, render-to-texture targets, `xud/text`, the full overlay; `pass.insert_after` so a game can record its own pass | — | `case_text.dux`; `core_rendertarget` ported headless; an example that records its own pass, reviewed against §8.12 |
| **M9** | xudlib | Audio and polish | vendored `miniaudio` with streaming (R7), spatial sound, screenshots, `--headless` on every example, `xud-inspect` | — | the ported example set runs; leak gate zero; §14's budgets measured |

Then 1.0 is: all 24 xudlibc examples ported or explicitly dropped with a reason, the §14 budgets met
on one real GPU, no `⚑` left in this document because M0 landed what they marked, and the anchor
sample still the first thing a new user types.

---

