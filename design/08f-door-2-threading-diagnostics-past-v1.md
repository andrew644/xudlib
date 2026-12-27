# xudlib design · §8 Door 2: threading, diagnostics, the road past v1

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§8.14 – §8.16**.

### 8.14 Threading, stated before it is needed

**v1 is single-threaded for recording and submission.** One thread does the frame: poll, cull,
sort, record, submit, present. The reasons are not laziness — the validation layer's object
lifecycle is simpler, `vkCmd*` needs no locking, and every milestone in §16 can be proven without a
thread. Three things are done now so that adding a thread later is a change and not a rewrite:

1. **No hidden globals in the recording path.** The command buffer is always a parameter of every
   door-2 call, so a second thread can record into its own.
2. **Loads are already separated from recording.** `model.load` uploads through the staging ring
   and never touches a command buffer that a frame is using, so asset I/O and decoding can move to
   a worker the day `std/threads` exists (L-8).
3. **The draw list is a plain array of POD records** built during `begin_frame..end_frame`, so the
   cull/sort stage is a pure function over it — the obvious first thing to parallelise.

What is *not* allowed, ever, because it is the bug that costs weeks: two threads allocating from
the same arena, two threads writing one staging ring, or a resource created on a worker while a
frame that will read it is already recorded. The debug build asserts the single-writer rule per
subsystem; the check costs nothing because `context` already names the owning thread.

The planned order when threads arrive: (a) asset decode off-thread, upload on-thread; (b) cull +
sort off-thread into a double-buffered draw list; (c) multi-thread recording per pass, which
needs a `VkCommandPool` per thread and is the last one, because it is the only one that makes
barriers a race.

### 8.15 Diagnostics: the engine you can debug is the engine that gets used

| Mechanism | Debug build | Release build |
|---|---|---|
| Validation layers | all advertised layers enabled, `VK_LAYER_KHRONOS_validation` expected present (verified installed) | none |
| `VK_EXT_debug_utils` messenger | **installed**, with the severity bits set to error+warn+perf+validation and the message callback running on the submitting thread (it is a C callback, and M0 delivers that ability: §15 L-3). Messages land in the engine's own ring buffer, counted, and the overlay's last line is `validation: N` | n/a |
| Object names | `vkSetDebugUtilsObjectNameEXT` on every image, buffer, and pipeline at creation (the L-3 ability M0 delivered makes it writable in Dux) — `tex:hero_armor`, `buf:draw_list[2]`, `pass:main` | off |
| Debug markers | `vkCmdBeginDebugUtilsLabelEXT` per pass, so RenderDoc/validation output reads `pass: main`, not `#1247` | off |
| Stats | draw calls, triangles, pipelines, instanced batches, descriptor updates, arena bytes, staging bytes high-water, GPU timestamps where the queue supports `pipelineStatisticsQuery`/timestamp queries | a one-line `g.stats()` string, always available, zero cost when the overlay is off |
| Leaks | every handle table reports its live count at `g.close()`; a non-zero count is a test failure (§13.4) | off |
| Device lost | one error, one message, and the honest advice: check the overlay log, or the ICD version | same |

Two standing rules. First: **no validation error is allowed to be ignored.** The messenger counts
them, and CI *also* greps stderr for the string `Validation` in any render test (§13.3) — two
independent paths, because a validation layer that cannot be silenced is the cheapest correctness
feature a renderer has. Second: every subsystem's `stats()` string is machine-parseable
(`key=value` pairs), because the tests diff them and the overlay prints them verbatim.

A third, from R4: a door-2 call with no entry in `docs/api/` is a build failure. Door 2 is public
from the first commit, so "documented" cannot be a later milestone. `AGENTS.md` keeps comments out
of the code, so the entry is a page beside the source rather than a `///` line above the
declaration — the same obligation, discharged by `docs/api/<module>.md` and checked by
`tools/doccheck` (§13.1, ring 4).

### 8.16 The road past v1 (so it is designed-for, not improvised)

Nothing here is v1; the point is that the v1 shapes do not block it.

| Later | What it needs from v1's design | Where it lands |
|---|---|---|
| Ray-traced reflections / GI (xudlibc S4.3) | a `BufHandle` for BLAS/TLAS bytes, `target`-shaped images, the descriptor-set-0 array, and a pass slot before tonemap — all present | `src/pass/raytracing.dux`, `VK_KHR_acceleration_structure` + `deferred_host_operations` (**needs L-3: the deferred allocator is a callback**) |
| Mesh shaders / meshlets (S4.2) | the fixed pass list to add a cull compute pass, the instance table in set 0 | `shaders/ms/`, `cs/cull_meshlet.glsl` |
| TAA / motion vectors (S4.1) | a history target = a `TargetHandle`, per-object previous matrices = push constant space, jitter = a uniform field | `src/post/taa.dux` |
| Bindless without the extension | (already assumed) | — |
| Vulkan 1.4 / `VK_KHR_no_fragment_coverage` etc. | the version floor is one constant in `src/vk/instance.dux` | one line |
| A second backend | **not planned.** The `src/vk` seam is real, but a second backend is a second engine | — |

`[Q-13]` is closed by ruling R6: **ray tracing, mesh shaders, deferred and GI are out of v1.** The
table above is not a roadmap, it is the evidence that the v1 shapes do not foreclose them — which is
the only sense in which a non-goal can be designed-for.

---

