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
| **M3** | xudlib | Window and swapchain | GLFW platform, surface, swapchain, resize, `should_close`, the §4.2 frame loop, `xud/input` states — **done 2026-12-23**: the window, its surface, the swapchain and the in-flight wheel sit behind `xud/gfx`'s five frame-loop calls (`show`/`grab`/`paint`/`present`/`skip`, [docs/api/gfx.md](../docs/api/gfx.md)), and `xud/input` publishes the states table; `should_close` lives at the platform (`closing`/`ask_to_close`) until `xud/game` gives it door 1's name in M4 | L-3 (GLFW callbacks, debug messenger) | `examples/hello_window.dux` — built by the gate, run with `XUD_FRAMES`/`XUD_HIDDEN`; the headless wheel (`case_wheel`, seven rounds) proves the same loop minus the surface, and `case_resize` remakes the swapchain mid-loop and keeps drawing, validation 0; colour on screen still wants a box with a live compositor |
| **M4** | xudlib | Door 1 exists | `xud/game`, `xud/shapes`, `xud/camera`, depth, MSAA, the frame arena, the overlay; door-2 pass/target/buffer handles with their docs | L-4 (`pub`), L-6, L-9, L-10, L-11 | **§1's anchor sample compiles and runs unchanged**; `case_cull.dux` green; `doccheck` passes — **done 2026-12-23**: `xud/game` (`start`/`begin_frame`/`end_frame(cam)`, [game.md](../docs/api/game.md)), `xud/shapes` (arena-backed `cube`/`grid`), `xud/camera` (orbit/free, Gribb-Hartmann frustum), D32 depth + device-picked 4x MSAA resolved straight into the swapchain, the per-slot frame arena (rewind at `begin`, double at need), the fps overlay through a built-in 5x7 face, and door-2 handles `Target`/`Pass`/`Buffer`; `examples/anchor.dux` is §1's sample verbatim, built and run by the gate (`XUD_FRAMES`/`XUD_HIDDEN`). Two packages whose names ended in the same word used to collide at delivery even under an alias; duxlang now files an aliased package under the word its imports wrote, which the overlay's naming (`xud.gfx.letters`) predates but no longer needs |
| **M5** | xudlib | Materials, lights, shadows | PBR + unlit, 1 directional + 64 point + 16 spot (R5), the **light-cull compute pass**, 2-cascade CSM, HDR target, tonemap; `xud/material`, `xud/light` | — | `case_shadow.dux`; `case_light_cull.dux` (a light behind the camera is absent from its cluster); `examples/models_lighting.dux` — **done 2026-12-24**: `xud/material` ([material.md](../docs/api/material.md)) and `xud/light` ([light.md](../docs/api/light.md)) pack the frame's surface recipe and light rig; `xud/pass/scene` is the fixed pass sequence (two shadow sheets → cull compute → HDR main → tonemap) and `kit` grows the lit draw path beside the unlit one; `case_shadow` proves the sun's shade lands under the block and nowhere else, `case_light_cull` reads the cluster grid back and finds the light in view but never the one behind the eye, and `examples/models_lighting` runs the whole graph on a live window with the two cascades and a circling lamp (gate-built, run hidden under `XUD_FRAMES`); the wheel now grows one cell per swapchain image, which is what a driver that asks for more than three images needs to keep present semaphores honest |
| **M6** | xudlib | Assets | vendored `cgltf` + system `stb_image`, the asset cache, `model.load`, textures with mips, the pipeline-cache blob | L-8 (`std/fs`) | `examples/hello_model.dux`, `hello_textured_model.dux`; the `gltf` fixtures green |
| **M7** | xudlib | Skinning and animation | joints in a storage buffer, skinning VS, linear/step/cubic animation | — | a `hello_model` variant whose vertex moves between frames, asserted by pixel diff |
| **M8** | xudlib | Post chain, text, the escape hatch | bloom, FXAA, render-to-texture targets, `xud/text`, the full overlay; `pass.insert_after` so a game can record its own pass | — | `case_text.dux`; `core_rendertarget` ported headless; an example that records its own pass, reviewed against §8.12 |
| **M9** | xudlib | Audio and polish | vendored `miniaudio` with streaming (R7), spatial sound, screenshots, `--headless` on every example, `xud-inspect` | — | the ported example set runs; leak gate zero; §14's budgets measured — **done 2026-12-26**: `xud/audio` wakes miniaudio on its own thread behind door 1 with three buses and `1/(1+d²)` distance falloff ([audio.md](../docs/api/audio.md)), every example answers `--headless` with a stamped PNG between the pass and the present, and `xud-inspect` reads a glb, a picture, a sound and a pipeline cache; `xud/stats` grew from a tally the engine keeps of itself and the game loop moved onto the fixed graph — shadow sheets, cull compute, HDR main, tonemap with bloom, the overlay pass the seven-line stat line rides in ([game.md](../docs/api/game.md)); the swapchain takes `B8G8R8A8_UNORM` so the tone map's one sRGB transfer lands on the image whole; `tests/leak_gate.dux` loads the fixtures, plays the hum and unloads everything at zero leaks, and the gate prints the §14 numbers per run — 12 warm pipelines (limit 24), 4 MiB staging (limit 8), 137 ms startup (limit 150) all `ok`, while CPU-per-frame and draw calls read `over` on llvmpipe, the draw-call line waiting on §10.3's instancing and every number awaiting a real GPU `ADMIN.md` still asks for |

Then 1.0 is: all 24 xudlibc examples ported or explicitly dropped with a reason, the §14 budgets met
on one real GPU, no `⚑` left in this document because M0 landed what they marked, and the anchor
sample still the first thing a new user types.

---

## M3's window, and the two things that hid it

The window half of M3 reached `glfwCreateWindowSurface` and stopped there. `glfw3.h` declares
its Vulkan entry points only when `GLFW_INCLUDE_VULKAN` was defined before the include, so a
program that wants them includes GLFW through a shim header of its own — precisely the
`cinterop/glfw/` shim §8.3 calls for, and it now stands at `cinterop/glfw/xud_glfw.h` with
`src/platform/glfw_raw.dux` importing it.

Two diagnostics met this work and both misrepresent what is wrong. A member that does not
exist under a qualified name reports *the module* as undeclared — `glfw3` is not declared in
this scope, when `glfw3` is right there and it is `glfw3.glfwCreateWindowSurface` that is
missing. And `duxc check` answers "no errors" about a program `duxc build` cannot compile:
path analysis of a C import happens in codegen only, so the checker is not evidence.

`#[c_header_dir]` is the attribute one would reach for by design, and it is a no-op — nothing
in the compiler reads it. `#[c_flag("-Icinterop/glfw")]` is what works today, and its path is
resolved against the working directory, which is why `tools/test.sh` runs from the repository
root.

