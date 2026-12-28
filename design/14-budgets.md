# xudlib design · §14 Budgets (so "powerful" means something)

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§14**.

## 14. Budgets (so "powerful" means something)

Numbers to hold in review. §3 found only `llvmpipe` on this box; it no longer does — the engine
selects the laptop's Iris Xe (ANV) and `case_budgets` prints `budget adapter=…` into the gate to
keep that honest. So these are measured for real, headless, on the integrated GPU, and the lines
that read `over` are engine work, not a CPU renderer's artefact.

| Budget | v1 target | How it is checked |
|---|---|---|
| Door-1 CPU per frame, 2 000 visible objects | < 1.5 ms | `g.cpu_ns()` minus `g.waits_ns()`, in an example that spawns 2 000 nodes |
| Draw calls | ≤ 1 per `(pipeline, vbo, material)` run; a 2 000-cube static scene ≤ 8 | `stats().scene_draws` — the world's own draws; `stats().draws` also counts the fixed graph (cull, post, overlay), which is a constant per frame |
| Pipelines | 0 created after frame 3 of any example | `stats().pipelines_created_this_frame` |
| Per-frame host allocations | 0 outside the frame arena | debug counter on the persistent allocator |
| `vkCmd*` calls per frame, 1 000 draws | ≤ 1 000 binds + 1 000 draws + one barrier per pass transition | debug counters, overlay |
| Staging bytes per frame | ≤ 8 MiB steady state, and 0 in a steady scene | `stats().staging` |
| Texture upload, 1024² RGBA with mips | ≤ 6 ms including `vkCmdGenerateMipmaps` | timing in the load path |
| Engine binary (release, with the SPIR-V table) | ≤ 1.5 MiB | CI size check |
| Startup to first frame, warm cache | ≤ 150 ms | harness timestamp |
| Shader variants | ≤ 24 pipelines warm for the example set | `xud-inspect` pipeline cache dump |

The draw-call line is paid two ways, and both live in the kit rather than in the game: a field of
instances (§10.3) folds into one `cmd_draw` per piece, and the shape shelf's baked records fold
too — consecutive arena records sharing a pipeline, a vertex buffer and a material ride one draw,
guarded so a model piece drawn between them breaks the run rather than being swallowed by it
(`stats().folded` counts the absorbed records). The shadow cascades fold the same arena range once
more, per sheet. What is left in `scene_draws` is the geometry itself: the 2 000-cube case draws
3.

The three that shape design decisions are already visible above: the pipeline budget is why the
vertex layout is frozen (§8.10) and specialisation constants exist (§8.11); the allocation budget
is why the frame arena exists (§4.2); the draw-call budget is why instancing is in §10.3 rather
than "later".

CPU time is *our* CPU time. `game` clocks each frame and separately clocks the nanos it sat in
`vkWaitForFences` (`frame.waits_ns`), and `case_budgets` prints the wall, the CPU and the fence
wait as three lines so a slow GPU cannot be mistaken for slow code and vice versa. The build the
gate runs matters for reading the first of those: duxlang's debug allocator mmaps every block with
a guard page — which is what makes the leak report and the overrun traps possible at all — and that
costs about 5 µs an allocation. A per-shape `makes` in the shape shelf was 10 ms of the 37 ms a
debug 2 000-cube frame used to spend; packing the material box on the stack instead left 5 ms.
The same binary built with `--release` runs the scene at about 1.8 ms. So the CPU line is read on
a release build; the debug build in the gate is where the leaks and the overruns are caught.

---

