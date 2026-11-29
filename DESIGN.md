# xudlib — Design Document

**This document is split.** This file is the index: the status, the rulings, and the map that
resolves every `§` reference. The prose lives in `design/`, one file per part, none over 6 KB —
read this file, then open only the parts the task touches.

Status: **the seven load-bearing questions were ruled on 2026-11-28 (R1–R7 below); §17 holds the
14 that remain.** The rulings and what they change are collected directly below and in §18; the
proposals that remain are marked as such. Code samples are written in the surface syntax of Dux as
it exists today (`~/repos/duxlang/example/*.dux` is normative); a `⚑` marks a line that needs an
item from §15 — and because of ruling R2, every ⚑ is scheduled to land before the code that needs
it.

### Rulings received

| # | Ruling | What it changes in this document |
|---|---|---|
| **R1** | **Independent of xudlibc.** `[Q-01]` closed; D1 stands as written | §2 unchanged; xudlibc stays an API-shape reference and a source of examples, never a dependency |
| **R2** | **The duxlang work comes first.** `[Q-03]` closed with the strongest answer available | The language gaps become **M0**, a milestone in `~/repos/duxlang`, before any engine code (§16). Every C-side workaround in this document is **deleted, not deferred**: no flag shim (§8.4), no `render_shim.h` (§8.6), no "direct calls because proc addresses do not cross" (§8.2), no generated-C-header SPIR-V (§8.11). Door 2 can be thin from the first commit, which was the whole design argument |
| **R3** | **Vendor `cgltf` and `miniaudio` under `src/native/`.** `[Q-08]` closed | §9.1 updated; `ADMIN.md` no longer asks for them. The repo is self-contained: clone and build |
| **R4** | **Both doors are public at once.** `[Q-02]` closed against the doc's preference | The separate "door 2 goes public" milestone is gone; every milestone documents what it builds in both doors. §8's surface is a published API from the first commit, and §13's gate grows a documentation check |
| **R5** | **64 point lights, 16 spots, 1 directional** (`[Q-06]`) | §8.13's big-number table is the spec, not an ambition; the light-cull compute pass moves from "later" into M5 |
| **R6** | **Ray tracing, mesh shaders, deferred and GI stay out of v1** (`[Q-13]`) | §8.16 is design-for, not a roadmap; §1.1 unchanged |
| **R7** | **Audio is in v1, on `miniaudio`** (`[Q-19]`) | §12 is a v1 subsystem; streaming music is *in*, because R2 lands the callback item that gated it |

**One boundary I have assumed for R2, and you should overrule me if it is wrong:** "the duxlang
work" means the items the engine actually needs — L-1, L-2, L-3, L-4, L-5, L-6, L-8, L-9, L-10,
L-11, L-13 — and **not** L-7 (SIMD) or L-12 (operator overloading), which §15 marks as not needed
and which would make M0 a language project instead of a prerequisite. If you meant all thirteen,
say so and M0 grows.

---

## How to read this document

| If a sentence says | it means | where it lives |
|---|---|---|
| `§8.6`, `§13.2` | a numbered section; the numbers never change | the map below |
| `R1` … `R7` | the owner's rulings, and what each one changed | this file, above |
| `[D1]` … `D29` | a decision, and the reason it was made | [`design/18-decision-log.md`](design/18-decision-log.md) |
| `[Q-01]` … `[Q-22]` | an open question for the owner, or a closed one | [`design/17a…`](design/17a-open-questions-q01-q11.md), [`17b`](design/17b-open-questions-q12-q22.md) |
| `L-1` … `L-13` | a gap in Dux, i.e. the scope of milestone M0 | [`design/15a`](design/15a-duxlang-m0-scope.md), [`15b`](design/15b-duxlang-gaps-L1-L4.md), [`15c`](design/15c-duxlang-gaps-L5-L9.md), [`15d`](design/15d-duxlang-gaps-L10-L13.md) |
| `M0` … `M8` | a milestone, and what proves it done | [`design/16-milestones.md`](design/16-milestones.md) |
| `⚑` | a line of code that needs an item from §15 | that item's row in §15 |
| `A` / "Appendix A" | a probe actually run on this box | [`design/a-probes.md`](design/a-probes.md) |

New here, in this order: [`§1`](design/01-vision.md) what we are building →
[`§5`](design/05-modules-and-layout.md) the tree →
[`§16`](design/16-milestones.md) what is done and what is next →
[`§15`](design/15a-duxlang-m0-scope.md) the language work that gates everything.

**Editing rules.** Edit the part file that owns the `§`; touch this index only when a ruling, a
decision or the map changes. Keep `§` numbers and `[Q-]/[D]/L-/M]` ids stable, because they are
how the parts cite each other. When a part is added, split, or renamed, update the map here in
the same commit.

---

## Map

| § | File | Contents |
|---|---|---|
| §1 | [`design/01-vision.md`](design/01-vision.md) | 1. Vision · 1.1 Non-goals (v1) |
| §2 | [`design/02-where-it-sits.md`](design/02-where-it-sits.md) | 2. Where xudlib sits |
| §3 | [`design/03-machine.md`](design/03-machine.md) | 3. The machine we measured (2026-11-28) |
| §4 – §4.3 | [`design/04a-door-1-the-game-api.md`](design/04a-door-1-the-game-api.md) | 4. Door 1 — the game API · 4.1 What it is · 4.2 The contract of a frame · 4.3 Naming, in one table |
| §4.4 – §4.5 | [`design/04b-door-1-errors-and-handles.md`](design/04b-door-1-errors-and-handles.md) | 4.4 Errors · 4.5 Handles and their caps |
| §5 | [`design/05-modules-and-layout.md`](design/05-modules-and-layout.md) | 5. Modules, repository layout, and how a game sees it |
| §6 | [`design/06-math.md`](design/06-math.md) | 6. Math |
| §7 | [`design/07-platform-layer.md`](design/07-platform-layer.md) | 7. Platform layer |
| §8 – §8.2b | [`design/08a-door-2-floor-and-entry-points.md`](design/08a-door-2-floor-and-entry-points.md) | 8. Door 2 — the Vulkan 1.3 backend · 8.1 Floor and required pieces · 8.2 Entry points: loaded tables, from the first commit · 8.2b The Dux ↔ Vulkan spelling that works today |
| §8.3 – §8.6 | [`design/08b-door-2-instance-swapchain-frame.md`](design/08b-door-2-instance-swapchain-frame.md) | 8.3 Instance, device, queues · 8.4 Swapchain · 8.5 Frame structure and synchronisation · 8.6 Dynamic rendering, not render passes |
| §8.7 – §8.10 | [`design/08c-door-2-memory-pipelines-descriptors.md`](design/08c-door-2-memory-pipelines-descriptors.md) | 8.7 Memory · 8.8 Pipelines · 8.9 Descriptors · 8.10 Buffers, images, samplers |
| §8.11 | [`design/08d-door-2-shaders.md`](design/08d-door-2-shaders.md) | 8.11 Shaders |
| §8.12 – §8.13 | [`design/08e-door-2-passes-lighting.md`](design/08e-door-2-passes-lighting.md) | 8.12 Passes: the fixed frame graph, and the door-2 escape hatch · 8.13 Lighting and materials |
| §8.14 – §8.16 | [`design/08f-door-2-threading-diagnostics-past-v1.md`](design/08f-door-2-threading-diagnostics-past-v1.md) | 8.14 Threading, stated before it is needed · 8.15 Diagnostics: the engine you can debug is the engine that gets used · 8.16 The road past v1 (so it is designed-for, not improvised) |
| §9 – §9.2 | [`design/09a-assets-formats-and-gltf.md`](design/09a-assets-formats-and-gltf.md) | 9. Assets · 9.1 Formats, and what decodes them · 9.2 glTF: the mapping, and the one callback problem |
| §9.3 – §9.5 | [`design/09b-assets-cache-tools-files.md`](design/09b-assets-cache-tools-files.md) | 9.3 The asset cache · 9.4 Tools, later, and what they will not be · 9.5 Files, bytes, and time |
| §10 | [`design/10-scene-cameras-collision.md`](design/10-scene-cameras-collision.md) | 10. Scene, cameras, collision, picking · 10.1 The transform hierarchy · 10.2 Cameras · 10.3 Culling and sorting (the part a game measures) · 10.4 Collision and picking (the non-physics physics) |
| §11 | [`design/11-text-and-debug-overlay.md`](design/11-text-and-debug-overlay.md) | 11. Text and the debug overlay |
| §12 | [`design/12-audio.md`](design/12-audio.md) | 12. Audio |
| §13 – §13.2 | [`design/13a-testing-the-gate-and-ring-1.md`](design/13a-testing-the-gate-and-ring-1.md) | 13. Testing: an engine is only "simple" if a mistake is cheap to find · 13.1 The gate · 13.2 Ring 1 — pure functions, no device, no display (the majority of the tests) |
| §13.3 – §13.5 | [`design/13b-testing-the-render-harness.md`](design/13b-testing-the-render-harness.md) | 13.3 Ring 3 — the headless render harness (how a frame gets proven) · 13.4 The leak gate · 13.5 Examples as tests, and tests as documentation |
| §14 | [`design/14-budgets.md`](design/14-budgets.md) | 14. Budgets (so "powerful" means something) |
| §15 (prose) | [`design/15a-duxlang-m0-scope.md`](design/15a-duxlang-m0-scope.md) | §15 What xudlib needs from duxlang: the M0 case, what R2 deletes, the M0 order, the cut line |
| §15 table 1/3 | [`design/15b-duxlang-gaps-L1-L4.md`](design/15b-duxlang-gaps-L1-L4.md) | L-1 bitwise ops (closed), L-2 C unions, L-3 function pointers and callbacks, L-4 `pub` |
| §15 table 2/3 | [`design/15c-duxlang-gaps-L5-L9.md`](design/15c-duxlang-gaps-L5-L9.md) | L-5 const arrays, L-6 `#[repr(C)]`, L-7 SIMD, L-8 stdlib fs/time/threads, L-9 pointer/slice ergonomics |
| §15 table 3/3 | [`design/15d-duxlang-gaps-L10-L13.md`](design/15d-duxlang-gaps-L10-L13.md) | L-10 formatting and diagnostics, L-11 `?` coercion, L-12 operator overloading, L-13 importer gaps |
| §16 | [`design/16-milestones.md`](design/16-milestones.md) | 16. Milestones |
| §17 table 1/2 | [`design/17a-open-questions-q01-q11.md`](design/17a-open-questions-q01-q11.md) | §17 Open questions — grill me: Q-01 – Q-11 (closed rows cite the rulings in DESIGN.md) |
| §17 table 2/2 | [`design/17b-open-questions-q12-q22.md`](design/17b-open-questions-q12-q22.md) | §17 Open questions: Q-12 – Q-22, and the three the document answers without asking |
| §18 | [`design/18-decision-log.md`](design/18-decision-log.md) | 18. Decision log |
| §19 | [`design/19-risks.md`](design/19-risks.md) | 19. Risks, honestly |
| App. A | [`design/a-probes.md`](design/a-probes.md) | Appendix A — the probes behind §3 and §15 |
