# xudlib design · §18 Decision log

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§18**.

## 18. Decision log

| # | Decision | Because |
|---|---|---|
| D1 | xudlib does not link, include or wrap xudlibc | §2 |
| D2 | Vulkan 1.3 floor, no 1.1/1.2 path, no OpenGL fallback | dynamic rendering + sync2 are what make the backend small |
| D3 | Dynamic rendering everywhere; no `VkRenderPass`/`VkFramebuffer` | §8.6 |
| D4 | Loaded function-pointer tables per instance/device, written in Dux from scratch; no volk | R2 puts L-3 in M0, and a table is what a thin layer needs (§8.2) |
| D5 | GLFW as the v1 platform layer, behind a `platform.Backend` seam | installed, verified working from Dux, gives the surface for free |
| D6 | Headless is a first-class platform backend | §1's fourth rule, §13.3, and a laptop with no display server |
| D7 | Own memory management (dedicated / pool / staging ring / readback ring), no VMA | VMA is C++; the allocator is testable without a device (§8.7, §13.2) |
| D8 | Handles are `{index, generation, kind}` with fixed table capacities | §4.5 |
| D9 | Frame-scoped arena rebound into `context` between `begin_frame`/`end_frame` | §4.2, and the only allocation model that makes door 1 simple |
| D10 | Three descriptor sets; per-draw data in 96 B of push constants | §8.9 |
| D11 | One interleaved vertex layout, `u32` indices | pipeline-count budget (§8.10, §14) |
| D12 | GLSL 450 AOT via `glslangValidator`; bindings declared in Dux, no `spirv-reflect` | §8.11 |
| D13 | SPIR-V embedded as a **generated Dux source file**; runtime directory load kept only as a debug override | R2 puts L-5 in M0, which retires the generated-C-header route (§8.11) |
| D14 | Right-handed, Y-up, −Z forward, glTF-compatible; the Y-flip lives in the projection matrix | §6 |
| D15 | Metallic-roughness PBR matching glTF 2.0 | the asset format and the engine agree (§8.13) |
| D16 | Single-threaded recording in v1, with the three preparatory rules | §8.14 |
| D17 | `Result` for everything fallible; `panic` only for broken invariants | §4.4 |
| D18 | No ECS; a node tree with a `rawptr` user slot | §10.1 |
| D19 | Collision = shapes, rays, swept sphere; no physics engine | §10.4 |
| D20 | Validation layers on in debug, and a `Validation` string in stderr fails a render test | §8.15 |
| D21 | Golden images are statistical, not byte-exact, with 6 checked-in fixtures | §13.3, `[Q-21]` |
| D22 | Language gaps are fixed in duxlang first (AGENTS.md), and — per R2 — **before** engine code, so no workaround is written at all | §15, §16 M0 |
| D23 | **R1:** xudlib is independent of xudlibc | owner ruling, `[Q-01]` |
| D24 | **R2:** M0 is the duxlang work; the engine starts after it. No C shims, no deferred thinness | owner ruling, `[Q-03]`; consequences threaded through §8.2, §8.4, §8.6, §8.11, §8.15, §9.2, §12, §15, §16 |
| D25 | **R3:** `cgltf` and `miniaudio` are vendored under `src/native/` | owner ruling, `[Q-08]`; §9.1 |
| D26 | **R4:** both doors are public from the first commit; `doccheck` is a CI ring | owner ruling, `[Q-02]`; §13.1, §16 |
| D27 | **R5:** 1 directional + 64 point + 16 spot, with the light-cull compute pass in M5 | owner ruling, `[Q-06]`; §8.13 |
| D28 | **R6:** ray tracing, mesh shaders, deferred and GI are out of v1 | owner ruling, `[Q-13]`; §8.16 |
| D29 | **R7:** audio is in v1 on `miniaudio`, streaming included | owner ruling, `[Q-19]`; §12 |
| D30 | **The API reference is a sidecar, not a doc comment:** every published declaration is documented in `docs/api/<module>.md`, and `tools/doccheck` (ring 4) fails the build when a `pub` name in `xud/` has no entry, when an entry names nothing, or when a new `xud/` module has no row in `docs/api/README.md` | R4 says documented, `AGENTS.md` says no comments in the code — the obligation is kept, the carrier moves (§13.1, §8.15) |

---

