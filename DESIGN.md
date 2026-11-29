# xudlib — Design Document

Status: **draft, for the owner's review.** Everything below is a proposal with a reason behind
it; the ones that genuinely need the owner's ruling are collected in
[§17 Open questions](#17-open-questions--grill-me) as `[Q-nn]`, and the language work that gates
the first milestones is in [§15](#15-what-xudlib-needs-from-duxlang-measured-on-this-box).
Code samples are written in the surface syntax of Dux as it exists today
(`~/repos/duxlang/example/*.dux` is normative); a `⚑` marks a line that needs an item from §15.

---

## 1. Vision

xudlib is a **3D game engine written in Dux, rendered with Vulkan 1.3.** A game is a directory
of `.dux` files, a `dux.mod` that names xudlib as a dependency, and nothing else: no editor to
launch, no scene format to satisfy, no build system beyond `duxc build`.

The anchor sample — this is the shape the whole document serves:

```dux
package main

import "xud/game"
import "xud/shapes"
import "xud/camera"
import "xud/math"

fn main() {
    g := game.start("xudlib: spinning cube")
    defer g.close()

    cam := camera.orbit(math.vec3(0.0, 1.0, 0.0), 6.0)

    while !g.should_close() {
        dt := g.frame_time()
        cam.turn(0.6, dt)

        g.begin_frame()
        shapes.cube(math.vec3(0.0, 1.0, 0.0), 2.0, 2.0, 2.0, math.GOLD)
        shapes.grid(100.0, 10.0)
        g.end_frame(cam)
    }
}
```

**"Powerful but simple" is not a slogan here; it is a structural rule.** Four things carry it:

1. **Two doors, one engine.** Door 1 (`xud/game`, `xud/shapes`, `xud/model`) is raylib-shaped:
   begin a frame, draw things, end it. Door 2 (`xud/gfx`, `xud/pass`) is a thin, honest Vulkan
   1.3 layer: command buffers, dynamic rendering, barriers, descriptors, pipelines. **Door 1 is
   written only against door 2's public surface**, so every convenience has a documented floor
   under it and nothing is hidden from a user who needs to reach past it.
2. **No Vulkan vocabulary to start.** No `VkResult`, no `Option<*vk.VkInstanceCreateInfo>`, no
   layout transitions, no subresource ranges in door 1. The first 500 lines of a game never
   name the API.
3. **No asset pipeline required.** A `.glb` path and a `.png` are enough: `model.load("hero.glb")`
   parses the document, uploads the buffers, builds the materials, keeps the textures.
   Tools for scene/import work come *later* (§9.4) and never become a prerequisite.
4. **The headless frame is a first-class target.** The engine can render to an image with no
   window and no display server, and a test can read those pixels back. That is what makes an
   engine testable under this repo's rules (§13) — and it is how every milestone gets proven.

### 1.1 Non-goals (v1)

Each of these is a project in disguise. They are out, not "out for now":

- **No editor, and no editor-shaped data model.** No GUI scene window, no property inspector, no
  live-reload of a running game. Later tooling (§9.4) is a CLI.
- **No 2D engine.** Text, debug overlay and screen-space quads exist because a 3D engine needs a
  HUD and a stat line; there is no sprite batching, no ortho-first path, no tile map.
- **No scripting VM, no bytecode, no hot reload.** Dux is the scripting language: AOT, fast, and
  already the language the game is written in.
- **No ECS framework.** xudlib ships a transform hierarchy and draw records (§10). Composition is
  the game's business; a game that wants an archetype store can put one on top.
- **No physics engine.** Transforms, AABB/sphere/capsule queries, ray casts against meshes,
  and a swept-sphere resolution helper — that is the whole of it (§10.4).
- **No OpenGL/EGL fallback, no Vulkan 1.1/1.2 path.** 1.3 or the engine says so at startup.
- **No ray tracing, no mesh shaders, no deferred G-buffer, no GI in v1.** §8.16 and `[Q-13]`.
- **No package registry, no engine-side build system, no code generation step for games.**
  `dux.mod`'s `[deps]` is the dependency mechanism; `duxc` is the build.
- **No `unsafe`-free guarantees theatre.** No borrow checker exists to switch off; the pointer
  types carry what they carry.

---

## 2. Where xudlib sits

| | **raylib** | **xudlibc** | **xudlib** (this repo) |
|---|---|---|---|
| Language | C | C11 | **Dux** |
| Backend | OpenGL | Vulkan 1.3 | **Vulkan 1.3** |
| API shape | immediate, globals | `XudResult` + out-params | **values + `Result<T, E>`, methods on records** |
| Editor | none | none | **none (by design)** |
| Built for | teaching | teaching + reference | **games, and tests that prove frames** |

**Decision [D1]: xudlib does not link, include, or wrap xudlibc.** It is a Dux engine that
happens to share a rendering target with a C library the owner already owns. The reasons are
written down so the decision is not quietly reversed:

- Wrapping xudlibc makes xudlib a *binding layer*, which is the one thing Dux's C interop exists
  to avoid needing. The engine's value is its frame model, resource model and ergonomics — all
  of which live above the `Vk*` calls.
- A C core under a Dux API means every design conversation ends at a C struct boundary, and the
  language's `Option`/`Result`/`context` story has to be re-invented in that C.
- xudlibc *is* still used, three ways: **(a)** its public header is the API-shape reference for
  door 1 (names, semantics, module split — the same way raylib is for xudlibc); **(b)** its
  Vulkan sequencing and its stage roadmap are prior art to copy decisions from, not code;
  **(c)** its examples are a ready-made checklist of what door 1 must be able to express.

raylib stays what it already is: an API-shape reference, never included, never linked.

---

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
| Bitwise operators | `\|`, `&`, `^`, `<<`, `>>`, `~` are **not in the language** | cannot build a `VkImageUsageFlags` → §15 L-1 (the blocker) |
| C callbacks into Dux | fn-pointer values cannot be cast to/from `rawptr` | debug messenger, allocator hooks, GLFW callbacks are all out → §15 L-3 |
| Record layout | a Dux record filled by a C `static inline` at C offsets read back field-for-field (`c size=40 off_d=16 off_e=24` → identical) | Dux records are C-layout today: byte blobs to the GPU are safe; `#[repr(C)]` is hygiene, not a blocker |
| `duxc test` | `#[test]` + `assert`, one process per test, leak report in the verdict | the test strategy in §13 is the harness as it ships |
| `[deps]` + `import "xud/game"` | a game in one directory compiled and ran against an engine in another (`1280x720 len_sq=9`) | §5's layout is verified, not sketched |
| `std/` | `prelude`, `c`, `fmt`, `math`, `mem`, `strings`. `math` is `sqrtf`; there is no `fs`, no `threads`, no `time` | the engine writes its own math, file and thread plumbing (§6, §9.5, §8.14) |
| `$DUX_STDLIB` | must name the **tree that holds `std/`** (`…/duxlang`), not `…/duxlang/std` | an env var in every shell and CI job |
| Vulkan runtime | loader 1.4.350; ICDs for the whole Mesa family; the reachable device is **`llvmpipe (LLVM 23.1.5, 256 bits)`, a CPU device, apiVersion 1.4** | headless GPU tests work today; perf numbers on this box measure nothing about real hardware |
| Validation | `VK_LAYER_KHRONOS_validation` installed | on by default in debug (§8.15) |
| Shader tools | `glslangValidator`, `spirv-val` present; no `glslc`, no `spirv-cross`, no `dxc` | GLSL 450 → SPIR-V with `glslangValidator -V`, validated in CI (§8.11) |
| Windowing | `glfw3` 3.4.0 (headers + pkg-config) **imports and runs from Dux** (`glfw 3.4.0`); `sdl3`/`sdl2-compat` also present | GLFW is the v1 platform layer (§7); the seam is kept so SDL3 can replace it |
| Display server | none in this session (`DISPLAY`/`WAYLAND_DISPLAY` unset, `XDG_SESSION_TYPE=tty`) | automated tests must be windowless; `ADMIN.md` asks for a session for the interactive examples |
| Single-header C libs | `stb_image.h`, `stb_image_write.h`, `stb_truetype.h` in `/usr/include`; **no `cgltf.h`, no `volk.h`, no `vk_mem_alloc.h`, no `spirv_reflect.h`, no `miniaudio.h`** | `[Q-08]` + `ADMIN.md`: install them, or approve vendoring under `native/` |

---

## 4. Door 1 — the game API

### 4.1 What it is

Namespace `xud/game` and its friends. One object owns the machine, one loop draws the frame, and
the drawing calls take values. The API deliberately has no state beyond the game handle, so two
games could exist in one process and a test can make one without touching a global.

```dux
import "xud/game"
import "xud/model"
import "xud/material"
import "xud/light"

fn main() {
    g := game.start(game.Desc {
        title: "rogue", width: 1600, height: 900,
        samples: game.SAMPLES_4,          ⚑ needs nothing; a plain enum
        vsync: true,
    })
    defer g.close()

    hero := model.load("assets/hero.glb")
    hero.set_material("armor", material.pbr({
        base_color: math.rgba(0.8, 0.82, 0.9, 1.0),
        metallic: 0.7, roughness: 0.35,
    }))

    sun := light.directional(math.rgb(1.0, 0.96, 0.9), 3.0, math.vec3(-0.4, -1.0, -0.25))
    sun.cast_shadow = true
    g.set_lights(&sun)

    cam := camera.third_person(hero.position())

    while !g.should_close() {
        dt := g.frame_time()
        hero.animate(dt)                       ⚑ vertex skinning is M6; today: rigid nodes only
        cam.update(g.input(), dt)

        g.begin_frame()
        g.draw_model(hero, cam)
        g.draw_text(g.stats_font(), 16, 16, g.stats())
        g.end_frame(cam)
    }
}
```

### 4.2 The contract of a frame

`begin_frame` / `end_frame` are the only order the user must respect, and what happens inside is
specified, not implied:

```
g.begin_frame()
  ├─ wait on this frame's fence (bounded by frames_in_flight = 3)
  ├─ acquire the next swapchain image   (LOST/SUBOPTIMAL → recreate, retry the frame)
  ├─ rewind this frame's arena and its staging sub-allocator
  ├─ reset this frame's command buffer, draw list, stats counters
  └─ bind this frame's arena as `context`, so everything allocated below dies here
       ↓ user code: door-1 draws accumulate into the draw list, or door-2 records directly
g.end_frame(cam)
  ├─ cull (CPU frustum/AABB today, GPU later) and sort by pipeline then depth
  ├─ upload the frame's staging bytes (one buffer, one barrier)
  ├─ record: shadow pass → main pass (dynamic rendering) → post chain → overlay → blit
  ├─ submit { image-available → render → present }, signal/drop fences
  └─ present, with the swapchain's present mode; OUT_OF_DATE handled here
```

Two consequences worth stating because they are what "simple" buys and costs:

- **Anything allocated between the two calls is frame-scoped.** `g.begin_frame()` rebinds the
  engine's arena into `context`, so `$"{}"` interpolation, `Vec.push`, a `Mat4` stack, a glTF
  parse — none of it needs a `free`, and none of it survives the frame. Long-lived data must be
  created before the loop or from a persistent allocator (`game.PERSISTENT`).
- **`end_frame` does not block** except on its own fence. There is no hidden `vkWaitForIdle` and
  there never will be; §14 puts a number on it.

### 4.3 Naming, in one table

| Thing | Rule | Example |
|---|---|---|
| module (file) | `snake_case` path under `xud/`, last segment becomes the namespace | `import "xud/render_graph"` → `render_graph.add(..)` |
| function | `snake_case` | `game.start`, `model.load`, `tex.upload` |
| type | `PascalCase` | `Game`, `Model`, `Camera`, `Result` |
| field / binding | `snake_case`, `:=` infers, `=` assigns | `frame_time`, `dt := g.frame_time()` |
| constant | `SCREAMING_SNAKE` | `gfx.MAX_LIGHTS`, `math.PI` |
| handle | `PascalCase` + `Handle` | `MeshHandle`, `TexHandle` |
| fallible call | returns `Result<T, E>`; **never** an out-param | `fn load(path: string) -> Result<Model, LoadError>` |
| builder-ish option | method on a pointer receiver, returns nothing | `sun.cast_shadow = true`, `m.set_roughness(0.4)` |

Dux has no `pub` (a known language open item), so visibility is by **directory**: anything under
`xud/` is engine-public, anything under `src/internal/` is engine-private and documented as such.
`[Q-05]` asks whether `pub` should be a duxlang prerequisite instead.

### 4.4 Errors

`?` exists and works (`v := inner()?` compiles and runs), but it cannot change the error type —
`?` handing back `A` inside a function returning `Result<_, B>` is `E0201` (§15 L-11) — so every
boundary between subsystems propagates with a written `match`. xudlib does not fight that; it keeps
the error type small and the common path short.

```dux
enum Error {
    Vk(vk.VkResult, string),      // a call failed; the string names the call
    Unsupported(string),          // the device/extension/feature is absent — a verdict, not a bug
    OutOfMemory,                  // host allocation
    OutOfDeviceMemory,            // VkResult OUT_OF_DEVICE_MEMORY / OUT_OF_POOL_MEMORY
    DeviceLost,                   // the device is gone: the only recoverable action is to restart
    SurfaceUnavailable,           // no display, no window, no visible format
    NotFound(string),             // an asset path named nothing
    Malformed(string),            // a file that exists is not a document we can read
    OutOfHandles,                 // a slot table is full — raise its cap or free something
    Internal(string),             // an invariant broke: report it, then close
}

fn device_idle(d: *Gfx) -> Result<(), Error> {
    return check(vk.vkDeviceWaitIdle(d.device), "vkDeviceWaitIdle")
}

fn check(r: vk.VkResult, what: string) -> Result<(), Error> {
    if r == 0 { return Ok(()) }
    if r == -4 { return Err(Error::DeviceLost) }
    return Err(Error::Vk(r, what))
}
```

Rules: a fallible function returns `Result` and nothing else; a `Result` that is dropped is a
warning the engine's own build turns into an error (`-D unused-result`); `panic` is reserved for
"the engine's own invariant broke", never for a missing file or an absent extension; the only
place an error becomes a `println` is inside the `xud/log` rung, so a game controls what its
player sees.

### 4.5 Handles and their caps

A handle is `{ index: u32, generation: u16, kind: u8 }` — 8 bytes, copyable, comparable, and
use-after-free is a generation mismatch that a debug build traps at instead of drawing garbage.
Handles are per-`Gfx` (an index from one device is meaningless in another, and the debug build
says so).

| Handle | Table capacity (v1) | Notes |
|---|---|---|
| `MeshHandle` | 16 384 | vertex+index pair, plus a GPU-side byte range |
| `TexHandle` | 4 096 | the descriptor array's width is frozen into the pipeline layout (§8.9) |
| `MatHandle` | 1 024 | a pipeline key + its uniform/push layout |
| `TargetHandle` | 256 | offscreen color+depth, for the post chain and render-to-texture |
| `PassHandle` | 64 | a recorded render pass in the frame graph (§8.12) |
| `BufHandle` | 8 192 | raw buffers for the door-2 user |
| `SndHandle` | 512 | audio, when it lands (§12) |

Every table has a `stats()` line in the overlay, and every `_test.dux` that leaks a slot makes
the leak report fail (§13.4).

---

## 5. Modules, repository layout, and how a game sees it

```
xudlib/
  DESIGN.md  todo.md  ADMIN.md  README.md  LICENSE.md  dux.mod
  xud/                     # ← the engine's public surface; `import "xud/<name>"`
    game.dux  camera.dux  shapes.dux  model.dux  material.dux  light.dux  text.dux
    input.dux  audio.dux  math.dux  gfx.dux  pass.dux  tex.dux  buf.dux  target.dux
  src/
    platform/              # window, input, clipboard, time:  glfw.dux (+ an sdl3 seam)
    vk/                    # the ONLY place that names Vk*: instance, device, swapchain,
                           # allocator, command, barrier, descriptor, pipeline, shader
    gfx/                   # door 2: the Vulkan layer in engine terms (buffers, images, passes)
    gfx/shapes/  gfx/batch/  gfx/skin/  gfx/text/       # door-1 rungs, written on door 2 only
    scene/                 # transform hierarchy, culling, sorting, picking
    load/                  # gltf, png, tga, hdr, wav, ogg, font; the asset cache
    post/                  # shadow chain, hdr→display, bloom, fxaa, (later) taa
    internal/              # allocators, slot tables, log, stats — not for games
    native/                # the C side, if vendored: cgltf.h, miniaudio.h … (§9.1, ADMIN.md)
  shaders/                 # GLSL 450; build.sh → SPIR-V; validate.sh → spirv-val
  examples/                # one file per feature; the door-1 checklist (from xudlibc's 24)
  tests/                   # *_test.dux (duxc test), golden/ (PNGs), render/ (headless frames)
  tools/                   # later: import, cook, shader build (§9.4) — CLI, never a GUI
```

Dependency direction is one-way: `xud/ → gfx/scene/post/load → vk/ → platform/ + native/`.
**`src/vk/` is the only code allowed to spell a `Vk*` type**, exactly as `dux_codegen` is the only
crate in duxlang that may touch LLVM. A review can therefore check "is door 1 clean" by grepping.

The engine's manifest, and a game's — both verified on this box:

```toml
# xudlib/dux.mod                          #  a game/dux.mod
[package]                                 #  [package]
name = "xudlib"                           #  name = "rogue"
version = "0.1.0"                         #
dux = "0.1"                               #  [deps]
                                          #  xud = "../xudlib"
[deps]                                    #
math = "src/math"                         #  `import "xud/game"` then compiles.
```

---

## 6. Math

`xud/math` owns `Vec2/3/4`, `UVec3`, `IVec3`, `Mat4` (column-major, 16 `f32`, `align 16`),
`Quat`, `AABB`, `Ray`, `Sphere`, `Capsule`, `Color` (linear `f32` RGBA + sRGB↔linear), and the
angles (`radians`, `degrees`, `lerp`, `smoothstep`, `clamp`, `wrap_angle`). It is pure Dux,
allocates nothing, and its records are what gets `memcpy`'d into staging buffers — the layout
probe in §3 says that is safe.

Methods, not operators, because Dux has no operator overloading:

```dux
struct Vec3 { x: f32, y: f32, z: f32 }

impl Vec3 {
    fn add(self, o: Vec3) -> Vec3 { return Vec3 { x: self.x + o.x, y: self.y + o.y, z: self.z + o.z } }
    fn scaled(self, k: f32) -> Vec3 { … }
    fn dot(self, o: Vec3) -> f32 { … }
    fn cross(self, o: Vec3) -> Vec3 { … }
    fn length(self) -> f32 { … }
    fn normalized(self) -> Vec3 { … }
    fn negated(self) -> Vec3 { … }
}

impl Mat4 {
    fn mul(self, o: Mat4) -> Mat4
    fn point(self, v: Vec3) -> Vec3          // w = 1
    fn direction(self, v: Vec3) -> Vec3      // w = 0
    fn transposed(self) -> Mat4
    fn inverted(self) -> Option<Mat4>
    fn perspective(fov_y: f32, aspect: f32, near: f32, far: f32) -> Mat4   // Vulkan depth 0..1, Y flipped
    fn look_at(eye: Vec3, target: Vec3, up: Vec3) -> Mat4
    fn compose(pos: Vec3, rot: Quat, scale: Vec3) -> Mat4
    fn decompose(self) -> (Vec3, Quat, Vec3)
}
```

`perspective` bakes the Vulkan Y-flip and the 0..1 depth range: **the engine's convention is
right-handed, Y-up, -Z forward, glTF-compatible, and the flip lives in the projection matrix —
never in the viewport and never in the winding** (front face is counter-clockwise everywhere).

`sin/cos/sqrt/acos/atan2/exp2` are declared per-use against libm the way `std/math` does it
(`#[link(name = "m")] extern "C" { fn cosf(x: f32) -> f32 }`), and `xud/math` re-exports them in
Dux shape. Mat4·Vec3 work is scalar; SIMD is a later optimisation with a bit-exact fallback
behind it (`-msimd=off` keeps golden images stable) — and it needs a duxlang feature (§15 L-7).

`[Q-04]` asks the owner to bless the method style (`a.cross(b)`, `m.point(v)`) or to fund
operator overloading in duxlang first. The doc's bet: method style is fine forever for a
game engine, because games read as *transform this, aim that, draw this* — not as equations.

---

## 7. Platform layer

`src/platform` is the only code that knows what a window is.

| Concern | v1 answer | Why |
|---|---|---|
| Window + surface | **GLFW 3.4** via `#[c_include("GLFW/glfw3.h")] #[c_pkgconfig("glfw3")]` (verified working from Dux), using `glfwCreateWindowSurface` | it is installed, it is small, it gives the surface for free, and it is the same choice xudlibc made |
| Headless | a platform backend with **no window and no surface**: `vkCreateInstance` + an offscreen target only | this is what the test harness uses (§13.3); a laptop with no display server must run the whole suite |
| Polling | `poll_events` once per frame, from the engine | GLFW's callback API needs function pointers, which do not cross (§15 L-3). Polling is also what an engine does anyway |
| Input | `xud/input`: key/mouse/gamepad states as `Pressed / Held / Released / Repeat`, axis pairs, dead-zone config | states, not events: a frame-skipping game cannot afford to miss an edge |
| Time | `clock()` from `clock_gettime(CLOCK_MONOTONIC)` through cinterop; `frame_time()` capped at 0.25 s | no `std/time` exists; a tabbed-out game must not teleport physics |
| Clipboard, cursor, icon, DPI | GLFW calls, door 1 | DPI-aware extents (framebuffer size, not window size) drive the swapchain extent |
| Wayland / X11 | whatever GLFW picks | `[Q-09]` — raw Wayland later, if a game needs something GLFW will not expose |

The seam: `platform.Backend` is a record of plain functions (`#[no_context]`, C-ABI-clean), and
`xud/gfx` only ever receives a `VkSurfaceKHR` plus an extent and a "does this device present on
this queue" question. Dropping GLFW for SDL3 (present on this box) is then a new file, and
`VK_EXT_headless_surface` is a third.

---

## 8. Door 2 — the Vulkan 1.3 backend

### 8.1 Floor and required pieces

`VK_API_VERSION_1_3` and nothing lower. Required device extensions: `VK_KHR_swapchain`.
Required instance extensions: whatever the surface demands (`glfwGetRequiredInstanceExtensions`).
Assumed-present 1.3 core and used unconditionally: **dynamic rendering**, **synchronization2**,
`VK_KHR_maintenance4/5`, `VK_KHR_copy_commands2`, subgroup operations, `shaderInt16`.
Optionally enabled when advertised: `VK_KHR_present_wait`, `VK_EXT_swapchain_maintenance1`,
`VK_EXT_private_data`, `VK_KHR_descriptor_buffer` (much later, `[Q-14]`).

### 8.2 Entry points

Today: link the loader (`#[c_link("vulkan")]`) and call the exported symbols directly. Verified
on this box: an instance create + physical-device enumerate + destroy, from Dux, against
llvmpipe.

The cost of the loader's device-function trampolines is real but small, and the mitigation is not
available yet (all `PFN_vk*` typedefs and both `vkGet*ProcAddr` entry points are skipped by the
C importer — §15 L-3), so the design does this:

- **v1: direct calls.** No hand-written function table, no `#[c_name]` shim farm, no volk. One
  less thing to be wrong about.
- The call sites live behind `src/vk/cmd.dux`, so a per-device table becomes a mechanical change
  (`gfx.cmd_bind_pipeline(cmd, ..)` today, `d.fns.bind_pipeline(..)` later).
- The duxlang item lands, then §8.2 gets rewritten to `vkGetInstanceProcAddr`-loaded tables and
  the trampolines disappear. Until then xudlib does not claim per-device dispatch.

### 8.2b The Dux ↔ Vulkan spelling that works today

The instance probe is the first program anyone will write, so the spelling is recorded here. It
compiles and runs against llvmpipe on this box:

```dux
#[c_include("vulkan/vulkan.h")]
#[c_link("vulkan")]
mod vk;
import "std/c";

fn probe() {
    app := vk.VkApplicationInfo { sType: 1,                 // VK_STRUCTURE_TYPE_APPLICATION_INFO
        pApplicationName: c"xudlib",
        apiVersion: 4206592,                                // VK_API_VERSION_1_3; see L-13
    }
    pa := &app                                              // bind, then cast: `&x as T` is &(x as T)
    info := vk.VkInstanceCreateInfo { sType: 1,
        pNext: 0 as rawptr,                                 // a `const void*` field is a plain rawptr
        pApplicationInfo: Some(pa as rawptr),                // a `const T*` field is Option<rawptr>
    }
    pi := &info
    inst: Option<rawptr> = None                             // handles are Option<rawptr>, not a type
    pin := &inst
    r := vk.vkCreateInstance(Some(pi), None, Some(pin))      // in-params Option<*T>, NULL is None
    count: u32 = 0
    pc := &count
    vk.vkEnumeratePhysicalDevices(inst, pc, None)            // two-call enumerate, second call fills
    dev0: Option<rawptr> = None
    vk.vkEnumeratePhysicalDevices(inst, pc, Some(&dev0))
    props := vk.VkPhysicalDeviceProperties {}
    vk.vkGetPhysicalDeviceProperties(dev0, &props)           // this one is *T, not Option<*T>
    match c.to_string(Some(&props.deviceName[0])) {          // a char[256] field: index 0, then std/c
        Some(name) => println($"device={name} type={props.deviceType} api={props.apiVersion}"),
        None => println("name unreadable"),
    }
    vk.vkDestroyInstance(inst, None)
}
```

Six rules fell out of it, and `src/vk/` encodes all six so no one rediscovers them:

| Situation | Spelling |
|---|---|
| `const void *pNext` field | `0 as rawptr`, or `Some(p as rawptr)` when there is a chain |
| `const VkXxx *pFoo` field | `Option<rawptr>` → `Some(&x as rawptr)` |
| `VkXxx *` out-parameter of a function | `Option<*VkXxx>` → `Some(&x)`; but check the header: some are plain `*T` |
| A handle (`VkInstance`, `VkDevice`, …) | `Option<rawptr>` — the typedef crosses as a *value*, so `new(vk.VkInstance)` and `make(vk.VkPhysicalDevice, 1)` are both errors (L-13) |
| A `char[N]` field (`deviceName`) | `&props.deviceName[0]` then `std/c.to_string` |
| A structure with a union anywhere in it | not available (L-2), hence `render_shim.h` (§8.6) |

### 8.3 Instance, device, queues

- Instance: api version 1.3, app/engine name from `game.Desc`, layers = "every validation layer
  the loader advertises" in debug (`VK_INSTANCE_LAYERS` respected, never a hardcoded name — the
  xudlibc rule), no layers in release.
- Adapter selection: prefer `PHYSICAL_DEVICE_TYPE_DISCRETE_GPU`, require `VK_KHR_swapchain`,
  require the maintenance/sync2/dynamic-rendering feature bits, require `samplerAnisotropy`,
  `fillModeNonSolid` (for `wireframe = true` debugging) and `independentBlend`. Selection is a
  pure function over a `Caps` record so a unit test can pin the ordering
  (§13.2) without a device. `g.set_adapter(index)` overrides; the overlay always prints the name.
- Queues: one graphics+present family, one transfer family if it exists (otherwise the graphics
  queue with external flags), one compute family if it exists (needed for §8.9's cluster build;
  its absence is a graceful `Unsupported`, not a startup failure).

### 8.4 Swapchain

`VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | VK_IMAGE_USAGE_TRANSFER_SRC_BIT` ⚑ (needs L-1), chosen
format preferring `B8G8R8A8_UNORM` + `SRGB_NONLINEAR` (the engine renders HDR to its own target
and tonemaps into the swapchain image in linear, so the swapchain colour space is `SRGB`),
present mode preference `FIFO` → `FIFO_RELAXED` → `MAILBOX` (`vsync: false` asks for mailbox).
`frames_in_flight = 3`. Recreation on `OUT_OF_DATE`/`SUBOPTIMAL`/extent-change/`VK_ERROR_FULL_SCREEN_EXCLUSIVE_LOST`, in exactly one place, `swapchain.recreate()`, which re-wraps the
images and re-creates the depth buffer and leaves every other resource alone — the only reason a
resize is safe.

### 8.5 Frame structure and synchronisation

Three frames in flight; per-frame: a command pool (reset per frame, `VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT`), one primary command buffer, one `imageAvailable` semaphore, one
`renderFinished` semaphore, one fence. Acquire waits the fence first, so at most one acquire is
ever outstanding per image. Present-wait (where supported) replaces the fence wait for the
"read this frame's target back" path, which is what the test harness uses to stay cheap.

Ownership rules, stated because barrier bugs are the expensive kind:

- Every resource records its current `VkImageLayout` and its owning queue family at creation, and
  the barrier helper takes `(resource, to_stage, to_access, to_layout, to_queue)` — never a
  hand-written pair of stage masks.
- Layout transitions happen **inside** a subpass where the API permits (the attachment's
  `initialLayout`/`finalLayout`), and between passes through `vkCmdPipelineBarrier2`. A unit test
  asserts the engine never records the same transition twice in a frame.
- Queue transfers: staging → upload queue → graphics, only for assets loaded at runtime; a
  transfer that starts on the wrong family is a debug-build trap.

### 8.6 Dynamic rendering, not render passes

The engine never creates a `VkRenderPass` or a `VkFramebuffer`. Every pass is a
`vkCmdBeginRendering`/`vkCmdEndRendering` pair over `VkRenderingAttachmentInfo`s — up to 8 colour
attachments, resolve via `VkRenderingAttachmentInfo.resolveAttachment`, depth+stencil as one.
Reasons: no render-pass-object explosion when the post chain grows, no framebuffer recreation on
resize, `VK_SUBPASS_EXTERNAL` disappears, and the whole "what are my attachments today" question
is answered by reading the frame graph instead of by grep. This is the single biggest reason the
backend can be small.

`VkRenderingAttachmentInfo.clearValue` needs a union (§15 L-2). Until the importer can spell
one, `src/vk/render_shim.h` — a header the program itself names, compiled into the program like
`example/glite.h` already proves — carries the attachment-info builders in C. That is a *bridge*,
annotated as temporary, not an architecture: when L-2 lands, the shim and the `extern "C"`
declarations around it are deleted in one commit.

### 8.7 Memory

No VMA (C++), so a small allocator lives in `src/vk/alloc.dux`, sized by what a game actually
does:

| Path | For | Policy |
|---|---|---|
| `dedicated` | images (via `vkBindImageMemory2` + `RK_dedicated_allocation`), buffers > 8 MiB | one allocation each |
| `buffer_pool` | vertex/index/uniform/storage, device-local | 64 MiB blocks, 256 B-aligned sub-allocation, free-list by size class |
| `staging_ring` | host-coherent uploads | one 32 MiB ring, one allocation, rewound when its fence signals; a write that would wrap takes a new sub-block instead |
| `readback_ring` | screenshots, GPU timestamps, culling results | 8 MiB, always host-coherent, `vkInvalidateCalibrated…`/mapped ranges per use |

Rules: no memory object is ever mapped twice at once; every mapping is unmapped before its block
is freed; the debug build wraps each block with a guard page the way the Dux debug allocator does,
so an out-of-range sub-allocation faults where it happens; `alloc.stats()` reports bytes, blocks
and the largest free run in the overlay. Every path is a pure-ish state machine over byte ranges,
which is why §13.2 can test it hard with no device at all.

### 8.8 Pipelines

- Cache key: `(shader module ids, vertex input layout, per-subpass attachment formats + sample
  count, blend state, depth-stencil, rasteriser, topology, push-constant range, set layout ids)`.
  Built lazily on first use, keyed by a 128-bit hash, with `VK_PIPELINE_CACHE_CREATE_EXTERNALLY_SYNCHRONIZED_BIT` off (single-threaded v1).
- A pipeline is created **once per (material × mesh vertex layout × pass format)**, not once per
  draw. The overlay shows `pipelines: N (M created this frame)`; a frame that creates pipelines is
  a hitch, and the stat line makes that visible rather than felt.
- Pipeline-state crates are out of scope for v1; the serialised `VkPipelineCache` blob is on disk
  (`~/.cache/<game>/pipeline-cache.bin`) — this needs file writing, which is C stdio today
  (§9.5). `[Q-11]` asks how eager the cache should be (warm on load from the asset manifest vs.
  lazy).
- Pipeline statistics and `VK_EXT_host_image_copy` stay off in release.

### 8.9 Descriptors

Three sets, and a plan to make them boring:

| Set | Lifetime | Contents |
|---|---|---|
| 0 | per frame | `sampler2D` array of **all** texture units (bindless-sized, `VK_DESCRIPTOR_BINDING_PARTIALLY_BOUND_BIT`), storage buffers (draw list, instance table, cluster/light grids), one uniform block for view + lights + material defaults |
| 1 | per material | one uniform buffer: base colour, metallic, roughness, emissive, uv transform, texture indices |
| 2 | per pass | shadow maps, HDR scene colour, bloom mips, the cluster grid — whatever that pass reads |

- Push constants carry the per-draw data: model matrix (64 B), material override flag + colour
  (16 B), texture indices (16 B) — **96 of the 128 budget**, so a per-object change never touches
  a descriptor.
- Updates go through `VK_EXT_descriptor_indexing`-style partially-bound arrays updated in place
  (the "hundreds of images, no per-object image-set switch" lesson from xudlibc's roadmap item
  S3.1), plus one pool per frame with a fixed layout. `vkUpdateDescriptorSets` runs on load, not
  per draw.
- A `layout.dux` builds set layouts from a Dux-side description list so no call site hand-writes
  a `VkDescriptorSetLayoutBinding` ⚑ (those are fine today; the *union*-typed writes
  (`VkWriteDescriptorSet`) are the ones waiting on L-2).

### 8.10 Buffers, images, samplers

- Vertices: position `float32`, normal `float32`, uv `float2`, colour `float32`, joints
  `ubyte4`+weights `float4` — one interleaved layout for everything, so the pipeline count stays
  sane. Indices `u32` always (a mesh that wants `u16` is a later saving, `[Q-15]`).
- Images: `B8G8R8A8_SRGB` / `R8G8B8A8_SRGB` for colour, `R16G16_SFLOAT` for normal maps,
  `R32G32B32A32_SFLOAT`/`B10G11R11_UFLOAT` for the HDR target, `D32_SFLOAT` for depth
  (`D24_UNORM_S8_UINT` when stencil is asked for). KTX2/Basis is a later import path, not v1.
- Uploads: one staging buffer per asset batch → `vkCmdCopyBufferToImage` with per-layer
  row padding recomputed on the CPU (the classic 4-byte alignment bug gets a test, §13.2).
- Samplers: three hand-made objects (linear-clamp, nearest-clamp, linear-repeat-aniso16) plus a
  per-texture override slot. Filter/wrap are door-1 setters.
- Every resource gets a debug name through `VK_EXT_debug_utils` once §15 L-3 lands; until then
  the validation layer's own object addresses are the only handle identity, which is the honest
  cost of not having callbacks (§8.15).

### 8.11 Shaders

GLSL 450 (`#version 450core`), Vulkan semantics, one entry point each, compiled ahead of time:

```
shaders/
  lib/     common.glsl   lighting.glsl   brdf.glsl   shadow.glsl   sampling.glsl
  vs/      model.glsl  sprite.glsl  sky.glsl  text.glsl  outline.glsl
  fs/      model_pbr.glsl  model_unlit.glsl  bloom_down.glsl  bloom_up.glsl  tonemap.glsl  fxaa.glsl
  cs/      cluster_build.glsl  cull_meshlet.glsl   (later)
  build.sh      glslangValidator -V -S <stage> -o ../spirv/<name>.spv
  validate.sh   spirv-val ../spirv/*.spv
```

No runtime compilation, no `VK_EXT_shader_object`, no GLSL→SPIR-V inside the engine. No
`spirv-reflect` either: descriptor bindings are **declared in Dux** next to the pipeline that
uses them, so a shader's binding numbers are a source file's fact and not a header's guess
(that is also why a missing `spirv_reflect.h` is not a blocker in §3).

Where the SPIR-V bytes live is `[Q-10]`. The options, in the order the doc prefers them:
1. **A generated Dux source file** (`spirv_table.dux`: `const MODEL_PBR: [u32; N] = &[…]`),
   produced by `shaders/build.sh` from the `.spv` files → zero file-system dependency at run
   time, one binary, tests can't forget to copy a directory. It needs L-5 (`const` arrays) to
   compile.
2. **Runtime load from a directory** (`assets/shaders/`) resolved relative to the executable —
   works today (verified: reading a file through C stdio into a `[]u8` and slicing it), and stays
   as the fallback/debug path so a shader can be swapped without a rebuild — the flag
   `--shader-dir` and the `XUD_SHADER_DIR` environment variable.
3. **A generated C header** (`spirv_gen.h`: `static const uint32_t MODEL_PBR[] = { … }` plus a
   `static inline const uint32_t* xud_spirv_model_pbr(void)` accessor) named by `#[c_include]`, so
   it is compiled into the program the way `example/glite.h` is. **Verified on this box**: the
   accessor crosses as `Option<*u32>`, `*(r + 3)` reads the right word, and the word count comes
   from `sizeof` so it cannot drift from the data (`magic=119734787 word3=3735928559 words=4`).

**v1 takes (3)** — it is proven today, it keeps the "one binary, no assets to copy" property, and
it is a 40-line generator in `shaders/build.sh`. (2) stays as the debug override. When L-5 lands,
the generator emits (1) instead and the C path is deleted in the same commit; nothing above
`src/vk/shader.dux` changes either way, because that module hands out `ShaderModule`s and does not
care where the words came from.

Specialisation constants carry the variants that are not worth a second shader source: alpha mode,
has-skinning, has-normal-map, cascade count, light count. One source, a family of pipelines —
this is what keeps §8.8's cache from becoming a combinatorial problem.

### 8.12 Passes: the fixed frame graph, and the door-2 escape hatch

The v1 frame is a **fixed sequence** of passes, not a general graph. A graph solver is a dependency
analysis nobody has asked for yet, and a fixed order is auditable in one screen.

```
per frame, into one command buffer
  0  shadow        2 cascades × 2048², D32_SFLOAT, no colour, depth-only, static+skinned draws
  1  main          HDR colour (B10G11R11, MSAA ×N) + D32_SFLOAT → resolve to the HDR image
  2  bloom_down    5 mips, 13-tap, one dispatch/draw per mip into the pre-sized mip chain
  3  bloom_up       additive accumulation back to mip 0
  4  tonemap       HDR + bloom → the swapchain image (ACES approx, dithered, sRGB encode)
  5  overlay       text and the debug stat line, always last, always after tonemap
```

Every pass is a record in `src/pass/graph.dux`:

```dux
struct Pass {
    name: string                 // shows up in the debug marker and the overlay
    color: Option<*Target>,      // None → the swapchain image
    depth: Option<*Target>,
    resolve: Option<*Target>,
    samples: SampleCount,
    load: LoadOp,                // Clear / Load / DontCare, decided by the pass, not by the user
    stage: PassStage,            // Shadow / Scene / Post / Overlay — drives barrier defaults
}
```

Door 1 owns passes 0–5 and the user never sees them. Door 2 adds what a game needs that the fixed
order cannot do:

| Handle / call | What it buys |
|---|---|
| `target.create(desc) -> Result<TargetHandle, Error>` | an offscreen colour or depth image (the render-to-texture of `core_rendertarget.c`) |
| `pass.begin(cmd, Pass { .. })` / `pass.end(cmd)` | a dynamic-rendering pair over the user's own attachments |
| `pass.insert_after(main, my_pass)` | a user pass between the fixed ones; the graph re-derives the barriers for it |
| `gfx.cmd_*(..)` | the raw command recorders — bind, draw, dispatch, copy, barrier2, push constants |
| `gfx.acquire() / gfx.submit() / gfx.present()` | the frame, if the user wants to own it instead of `end_frame` |

The rule that keeps this honest: **door 1 allocates nothing and records nothing directly.** If
`shapes.cube` cannot be written against door 2's public surface, door 2 is missing something and
the fix goes there.

`[Q-12]` asks whether the pass set above is the right v1 set — specifically whether bloom earns
its three passes now or whether tonemap-only is the honest default.

### 8.13 Lighting and materials

One material model in v1: **metallic-roughness PBR, forward, with clustered-ish limits high
enough that a game does not think about them.** glTF 2.0's `pbrMetallicRoughness` maps onto it
1:1, which is the reason it was chosen: the asset format and the engine agree, so `model.load`
needs no translation table.

| Light | Door 1 | In the uniform block | Limit |
|---|---|---|---|
| Ambient / IBL | `light.ambient(color, intensity)` | 1 `vec3` + a later cubemap slot | 1 |
| Directional (sun) | `light.directional(color, intensity, dir)` | view-space dir + shadow matrix | 1 |
| Point | `light.point(color, intensity, pos, radius)` | position + range, packed `vec4` | 64 |
| Spot | `light.spot(color, intensity, pos, dir, inner, outer, range)` | two `vec4` + cone cosines | 16 |

Lights are a plain array in a per-frame storage buffer with a used-count; culling lights per tile
is a later compute pass (xudlibc's S3.2 lesson: do it when the frame time says so). Shadows are
2-cascade CSM with a fixed distribution and PCF 3×3; a light asks for a shadow and the shadow pass
builds the map, no user code in between.

Material features, and the shader keywords they cost:

| Feature | Key | Notes |
|---|---|---|
| Base colour + factor | always | `base_color_texture.xform` carries UV offset/scale/rotation (the glTF KHR_texture_transform subset) |
| Metallic-roughness | always | one ORM texture, or scalars |
| Normal map | `has_normal` | OpenGL-compatible +Y, the glTF convention, stated once here |
| Emissive | `has_emissive` | goes into the bloom threshold |
| Occlusion | `has_occlusion` | a later pass, not v1 |
| Alpha | `alpha: Opaque / Mask / Blend` | from `material.set_alpha`; `Mask` gets `alpha_cutoff` |
| Unlit | `material.unlit()` | the sky, particles, debug geometry, the overlay |

Two rules: alpha-blended geometry is drawn in a separate, back-to-front pass after opaque, and
`blend_enabled` implies the depth pre-pass is skipped for that draw. Both are engine policy, so a
game cannot accidentally get sorting wrong in a way that looks like an engine bug.

`[Q-06]` asks whether clustered/forward with 64 point lights is the right v1 ambition, or whether
the honest v1 is 8 lights and a smaller shader.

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
| `VK_EXT_debug_utils` messenger | **cannot be installed today** — a callback is a function pointer, which does not cross (L-3). Until it lands, validation output is whatever the layer writes to stderr, and the loader's `VK_LOADER_LAYERS_ENABLE` / `VK_LAYER_ENABLE_MESSAGE_SEVERITY` env vars are the knob | n/a |
| Object names | also L-3 (`vkSetDebugUtilsObjectNameEXT` takes a struct, not a callback — the *naming* call itself is fine; what is missing is a typed declaration of it, since it is a `PFN_`-adjacent entry point in some loaders) | off |
| Debug markers | `vkCmdBeginDebugUtilsLabelEXT` per pass, so RenderDoc/validation output reads `pass: main`, not `#1247` | off |
| Stats | draw calls, triangles, pipelines, instanced batches, descriptor updates, arena bytes, staging bytes high-water, GPU timestamps where the queue supports `pipelineStatisticsQuery`/timestamp queries | a one-line `g.stats()` string, always available, zero cost when the overlay is off |
| Leaks | every handle table reports its live count at `g.close()`; a non-zero count is a test failure (§13.4) | off |
| Device lost | one error, one message, and the honest advice: check the overlay log, or the ICD version | same |

Two standing rules. First: **no validation error is allowed to be ignored** — CI fails on the
string `Validation` in stderr of any render test (§13.3), which is the only way to catch what the
missing callback cannot. Second: every subsystem's `stats()` string is machine-parseable
(`key=value` pairs), because the tests diff them and the overlay prints them verbatim.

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

`[Q-13]` asks for a ruling: confirm ray tracing and mesh shaders stay out of v1, or name the
milestone where one of them becomes in scope.

---

## 9. Assets

### 9.1 Formats, and what decodes them

The engine is 3D, so glTF is the document format and everything else is a texture or a sound.

| Kind | Formats in v1 | Decoder | On this box |
|---|---|---|---|
| Model | **glTF 2.0** (`.gltf` + sidecars, `.glb`) | `cgltf` (single header, MIT) | **missing** → §9.2, `[Q-08]`, `ADMIN.md` |
| Texture | PNG, TGA, HDR, BMP, JPG, PSD, PIC, PNM | `stb_image` | present (`/usr/include/stb_image.h`) |
| Texture write (screenshots, golden images) | PNG, TGA, BMP | `stb_image_write` | present |
| Font | TTF (and OTF with truetype glyf tables) | `stb_truetype` | present |
| Sound | WAV (uncompressed) in v1; OGG/Opus when audio lands | engine-side WAV header parse, then `miniaudio` | `miniaudio.h` **missing** |
| Later | KTX2 + Basis Universal, `.mesh` (cooked), `.xudasset` | a tool (§9.4) | out of v1 |

The single-header decision is not style. Dux's C interop crosses functions, structs, enums and
`static inline` code; it does not cross C++ (which rules out VMA and any ImGui build) and does not
cross unions or function-pointer typedefs (which rules out parts of SDL, miniaudio's backend
tables, and cgltf's `free_func`/`malloc_func` callbacks — see §9.2). A header that is C11, uses no
unions in the API you call, and takes no callbacks is a header xudlib can use *today*.

### 9.2 glTF: the mapping, and the one callback problem

`cgltf` parses into a struct tree the engine walks once, at load. The mapping:

| glTF | xudlib |
|---|---|
| `mesh.primitives[]` | one draw record per primitive, each with its own `MatHandle`; one vertex buffer per primitive sharing the §8.10 interleaved layout |
| `accessor` (byte offsets/strides) | copied into a staging block, then one `vkCmdCopyBufferToImage`-equivalent per buffer; accessors are never pointed at from the GPU |
| `material` | `material.pbr{..}` + `set_alpha` from `alphaMode`/`alphaCutoff` + texture slots → `TexHandle`s |
| `texture` + `sampler` | `TexHandle` (mips generated once at upload) + one of the three samplers, or a per-texture override |
| `node` hierarchy | the scene transform tree (§10.1): TRS or a `matrix`, local, right-handed |
| `scene` / default scene | `Scene` — a flat drawable list plus the node tree it indexes |
| `skin` + `joint` + `animation` | M6: joint matrices into a per-model storage buffer, skinning in the vertex shader, `LINEAR`/`STEP`/`CUBICSPLINE` input samplers |
| `extensions` | `KHR_texture_transform` (subset), `KHR_materials_emissive_strength`, `KHR_materials_ior`; anything else is a warning, not a failure |
| `bufferView` pointing at a `.bin` | resolved relative to the document; a `.glb` needs no second file |

**The callback problem, and its cheap fix.** `cgltf_set_allocator`/`cgltf_free` want function
pointers, which do not cross (L-3). xudlib therefore does not use them: it calls
`cgltf_parse` with the default allocator, walks the tree into engine-owned records inside the
frame's arena, and calls `cgltf_free` once at the end of `model.load`. The consequence is one
extra copy of the *parsed metadata* (not the pixel or vertex bytes, which go straight from the file
buffer into staging) — invisible next to the file read, and it keeps the loader inside the arena
discipline. `src/load/gltf.dux` is the only file that names cgltf, and the day the C importer
crosses typedefs, this paragraph gets shorter, not longer.

### 9.3 The asset cache

```
load(path) → cache.lookup(path) → hit: return the handle
                                 → miss: read bytes → decode → upload → insert → return
```

Keys are the path *as given*, normalised, plus a content hash used only for the debug "the file
changed under us" warning — a game that overwrites an asset on disk gets a log line, not a
surprise re-upload. The cache owns the `MeshHandle`/`TexHandle` it created and frees them at
`g.close()`, in reverse creation order (a material referencing a texture is freed before the
texture). Reload-on-change is a debug-build `g.reload_assets()`, never automatic.

Where the bytes come from is one function, `read_file(path) -> Result<[]u8, Error>` (§9.5). Every
loader goes through it, so a future zip/pak filesystem is one function and not a refactor. There is
no async loading in v1: a load between frames is fine, a load during a frame shows up in the
overlay, and §14 says what to do about it.

### 9.4 Tools, later, and what they will not be

`todo.md` says tools may come later; this document's position is that they stay CLI and stay out of
the game's build:

| Tool | Does | Never does |
|---|---|---|
| `xud-cook` | `.glb`/`.png` → the cooked form (§9.1 later), mip-chain and BC encode, the shader table (§8.11) | become required to build a game |
| `xud-import` | FBX/OBJ → `.glb`, by shelling out to `assimp`/`blender` if installed | own a format |
| `xud-shaders` | `.glsl` → `.spv` + `spirv-val` + the generated table | compile at run time |
| `xud-inspect` | print a `.glb`/texture/sound, print the pipeline cache contents | render anything |

The reason to insist on "never required": the anchor sample in §1 has no build step beyond
`duxc build`. A game must be cloneable and runnable without a converter.

### 9.5 Files, bytes, and time today (the C shim that works)

Dux ships no `std/fs`, no `std/time`, no `std/threads`. Verified on this box, and used by every
milestone until L-8 lands:

This is the version that compiles and runs here today (`read 382 bytes first=35`), with the three
places a C programmer gets surprised marked:

```dux
#[c_include("stdio.h")]
mod cs;

fn read_file(path: string) -> Result<[]u8, Error> {
    if Some(h) := cs.fopen(path, c"rb") {       // `string` -> `*c_char` is free; C's NULL is None
        cs.fseek(h, 0, 2)                       // SEEK_END
        n := cs.ftell(h) as u64                 // c_long -> u64 is a written `as`
        cs.fseek(h, 0, 0)
        buf := make(u8, n)                      // []u8, zero-initialised, context allocator
        p := &buf[0]                            // bind first: `&buf[0] as rawptr` parses as
        got := cs.fread(p as rawptr, 1, n, h)   //   &(buf[0] as rawptr) — L-9
        closed := cs.fclose(h)
        if got != n || closed != 0 { return Err(Error::Malformed(path)) }
        return Ok(buf[0..n])
    }
    return Err(Error::NotFound(path))
}
```

Three facts that are not obvious and are paid for in probes: a `match` in `return` position needs
its arms to agree, and a `return Ok(..)` inside a block arm makes that arm a `()`, which is why the
shape is `if Some(h) :=` plus trailing returns rather than `return match`; the pointer handed to
`fread` has to be bound to a name before it is cast (§15 L-9); and the buffer this returns is the
caller's to `del` — forgetting produced the leak report (`leaked 382 bytes, allocated at rf3.dux:11`)
that §13.4 is built on.

Rules that come from having lived with this: one `fopen` per file, always closed on every path
including the error path (a leaked `FILE` is a leaked descriptor, and the leak report does not catch
it); `ftell` before `fseek(0, SEEK_SET)` or the value is meaningless; `size_t` is `u64` here and is
written as such; text is UTF-8 bytes and nothing pretends otherwise. `write_file` is the same nine
lines with `c"wb"`, and it is what the screenshot/golden path (§13.3) and the pipeline-cache blob
(§8.8) use.

`string ↔ *c_char` also goes through `std/c` (`to_string`, `to_string_lossy`) when a C call hands
back a `char *`; `DUX_STDLIB` must point at the tree that holds `std/` or the import fails with a
message naming `std/c.dux` (§3).

---

## 10. Scene, cameras, collision, picking

### 10.1 The transform hierarchy

```dux
struct Node {                      // a scene node: transform + the drawable it points at
    position: Vec3
    rotation: Quat
    scale: Vec3
    local: Mat4                    // recomputed when dirty
    world: Mat4                    // parent.world * local, computed by one walk
    parent: Option<*Node>
    first_child: Option<*Node>
    next_sibling: Option<*Node>
    mesh: Option<MeshHandle>
    material: Option<MatHandle>
    visible: bool
    world_dirty: bool
}
```

`g.draw_node(root)` walks, marks dirty ranges, computes world matrices once per frame per
subtree, and appends draw records. Nodes live in an arena that belongs to the `Scene`, not the
frame — a scene graph is long-lived, and §4.2's frame arena would delete it. `world_dirty` exists
so that a static level costs one walk at load and nothing after, and so a game that moves 200 of
10 000 nodes pays for 200 subtrees.

There is no component model. A node has a mesh, a material, a visibility bit, a `user` slot
(`rawptr`) and nothing else; games that want more hang their own record off the `user` slot. This
is the §1.1 non-goal ("no ECS") made concrete: the engine ships a tree and a draw list, because
that is what a renderer actually needs from a scene.

### 10.2 Cameras

`xud/camera` is a record of numbers plus four functions, and the engine's only knowledge that a
camera exists:

```dux
struct Camera {
    position: Vec3
    yaw: f32                         // radians, engine convention: -Z forward, +Y up
    pitch: f32
    fov_y: f32
    aspect: f32
    near: f32
    far: f32
    view: Mat4                       // cached, rebuilt when position/yaw/pitch change
    proj: Mat4                       // rebuilt when fov/aspect/near/far/extents change
    view_proj: Mat4
    frustum: Frustum                 // six planes, in world space, from view_proj
}
```

`camera.orbit(target, distance)`, `camera.third_person(target)`, `camera.first_person(origin)`,
`camera.top_down(area)`, `camera.ortho(width, height)` and `camera.from_matrix(m)` build one;
`cam.turn(dx, dy)`, `cam.move(dx, dy, dz, dt)`, `cam.zoom(delta)`, `cam.look_at(target)` and
`cam.update(input, dt)` drive it; `cam.pick_ray(px, py, viewport)` turns a mouse position into a
`Ray`. Pitch is clamped to ±89.9° so no game ships a flip. The projection bakes the Vulkan
depth range and the Y flip (§6), so a door-1 user never learns that NDC is upside down.

### 10.3 Culling and sorting (the part a game measures)

Per frame, in this order, all of it pure functions over arrays so §13.2 can pin it:

1. **Visibility walk**: skip a subtree when `!visible`; test its world AABB against the frustum; a
   miss skips the subtree, not just the node.
2. **Occlusion**: none in v1. A conservative portal/room system is the honest next step, and it
   needs the scene to describe rooms, which is a game's data, not the engine's.
3. **Bucketing**: opaque first with a depth pre-pass, then masked, then blended back-to-front by
   view-space depth of the AABB centre.
4. **Sorting inside a bucket**: pipeline key, then vertex buffer, then material set, then depth.
   The goal is one `vkCmdBindPipeline` per run and no descriptor-set-1 change inside a run.
5. **Instancing**: same `(mesh, material)` and a `!= 1` instance count → one indirect draw. The
   instance table is a storage buffer filled from the arena (`models_instanced_field.c` is the
   acceptance test).

The stats line reports `draws`, `batches`, `instances`, `instanced_saved` so a game can see the
difference between "2 000 objects" and "2 000 draws".

### 10.4 Collision and picking (the non-physics physics)

| Query | Door 1 | How |
|---|---|---|
| AABB ↔ AABB, sphere ↔ sphere, AABB ↔ sphere | `math.aabb_intersects_aabb(..)` etc. | pure functions, unit-tested |
| Ray ↔ AABB, ray ↔ sphere, ray ↔ triangle | `math.ray_hits_aabb(..) -> Option<f32>` | slab test, Möller–Trumbore |
| Ray ↔ scene | `g.pick_ray(ray, PickFilter) -> Result<Pick, Error>` | AABB broad phase over the visible nodes, then triangle narrow phase on the hit meshes; returns node, triangle index, `t`, UV, world point |
| Ray ↔ screen point | `g.pick_at(px, py)` | `cam.pick_ray` + the above |
| Ground snap | `g.ground_y(x, z)` on a heightmap mesh (`models_heightmap_rendering.c`) | bilinear on the cached height row |
| Box overlap resolution | `math.resolve_aabb(motion, collider) -> Vec3` | smallest-axis push-out, the axis-aligned version of `models_box_collisions.c` |
| Swept sphere vs static AABBs | `math.sweep_sphere(origin, velocity, radius, colliders) -> f32` | per-axis clip; enough for a character controller, not a physics engine |

What is deliberately absent: rigid bodies, mass, joints, solvers, continuous collision, sleeping,
contacts, a scene query acceleration structure beyond a flat AABB array with a sort. A game that
needs those takes a physics library through cinterop; xudlib's job is to make the ray cast and the
AABB test fast, correct and free of allocation.

---

## 11. Text and the debug overlay

Text exists because a 3D engine without a stat line is hard to debug and a game without a HUD is
hard to play. It does not become a 2D engine (§1.1).

| Piece | Decision |
|---|---|
| Rasteriser | `stb_truetype` through cinterop: `stbtt_ScaleForPixelHeight`, `GetGlyphBitmap`, `GetFontHMetrics` |
| Atlas | one `TexHandle`, 2048², `R8_UNORM`, rows packed by height; a codepoint is inserted on first use, and the glyph record `{ u0,v0,u1,v1, bearing_x, bearing_y, advance }` lives in a per-font table |
| Layout | advance + `letter_spacing` + `line_spacing`, explicit `\n`, word wrap on a width, tab = 4 spaces. **No shaping**: no kerning pairs beyond `GetKerning` when present, no ligatures, no bidirectional text (`[Q-16]`) |
| Draw | one dynamic vertex buffer (quad per glyph, four vertices, index buffer reused), one unlit pipeline, set-1 uniform with the atlas + colour, drawn in the overlay pass with the pixel-space projection §8.12 pass 5 defines |
| API | `text.load(path, pixel_height) -> Result<Font, Error>`, `g.draw_text(font, x, y, s)`, `g.draw_text_aligned(font, rect, s, align)`, `g.measure(font, s) -> Vec2`, `g.text_width(font, s) -> f32` |
| Default font | a small baked bitmap font (ASCII 32–126, 8×16) compiled in, so `g.stats()` works before any font file is found — this matters because the overlay is the tool that tells you the font failed to load |

The overlay (`g.show_stats = true`) prints, in the default font, one line per stat group: fps and
frame ms (CPU/GPU), resolution and sample count, adapter name and apiVersion, draws/batches/
instances, pipelines (total, created this frame), arena and staging bytes, handle table live
counts, and validation error count. Every field comes from a `stats()` function that a test can
call without the overlay (§13.5). No immediate-mode UI toolkit: ImGui is C++, which the interop
rules exclude (§9.1), and a stat line does not need a widget library (`[Q-20]`).

---

## 12. Audio

Audio is the last subsystem in §16 and the one most likely to change the plan, so the design is
small on purpose.

| Piece | v1 decision |
|---|---|
| Backend | `miniaudio` (MIT, single header) through cinterop — it is C11, it needs no callbacks for the simple path (`ma_engine_init` + `ma_sound`), and it picks ALSA/PipeWire/JACK/Pulse off this box |
| Fallback | none. No device is a `Error::Unsupported("audio")` from `audio.init`, and the game runs silently |
| Sounds | `audio.load("shoot.wav") -> Result<SndHandle, Error>` → a decoded PCM buffer in one device-local buffer, played through a descriptor-free mixer owned by the engine |
| Streaming | a ring of N PCM blocks and a callback from the mixer thread — **needs L-3** (the callback), so streaming music is after the language item; v1 is "whole files in memory" |
| Spatial | `sound.play_at(handle, position, gain)`, listener = camera; distance attenuation `1/(1+d²/r²)`, an optional low-pass on the far distance |
| Music/bus | two buses: `sfx` and `music`, each with a master gain, set once at start |
| Door-1 API | `audio.start()`, `snd := audio.load(..)`, `g.play(snd)`, `g.play_at(snd, pos)`, `g.set_gain(snd, 0.5)`, `g.stop(snd)`, `audio.close()` |

`[Q-19]` asks the owner's ruling on scope: is audio in v1 at all, and is `miniaudio` acceptable
(vendored under `src/native/`, or installed) given that streaming needs a language item anyway?
The alternative — ALSA or PipeWire directly — is 300 lines of Dux-plus-cinterop that only has to
work on Linux, and it stays open as the answer if vendoring is refused.

---

## 13. Testing: an engine is only "simple" if a mistake is cheap to find

`AGENTS.md` says write unit tests where possible and do not commit unless they pass. For a renderer
that rule needs a definition of "possible", so here it is, in four rings.

### 13.1 The gate

```
duxc test                    # every *_test.dux, pure CPU, no device   → must pass
shaders/build.sh && shaders/validate.sh                                  → must pass
tests/render/run.sh          # headless frames on llvmpipe + golden diff → must pass
duxc build --target release examples/*.dux                               → must compile
```

CI runs all four, in rings: **ring 1** is the pure-Dux unit suite (§13.2), **ring 2** is the shader
table — `build.sh` then `spirv-val` (§8.11), **ring 3** is the headless render harness (§13.3), and
**ring 4** is the leak gate plus the examples run headless (§13.4, §13.5). Rings 1 and 2 are cheap
enough to run on every save; ring 3 takes seconds, not minutes, because it renders 1–3 frames per
case at 256×256.

### 13.2 Ring 1 — pure functions, no device, no display (the majority of the tests)

Everything the engine can compute without a `VkDevice` gets a test, and the module boundaries in
§5 exist partly so this is possible. The list, because these are the bugs that actually ship:

| Under test | The case that earns its keep |
|---|---|
| `math` | `perspective` against hand-computed NDC corners; `inverted` of a singular matrix returns `None`; `compose`/`decompose` round-trip; quaternion→matrix matches a table; the Y-flip and 0..1 depth are where §6 says they are |
| `alloc` (byte-range state machine) | overlapping free-list reuse; 256 B alignment of every returned offset; the wrap case in the staging ring; `stats()` after a known alloc/free sequence; a 0-byte request; a request larger than the block |
| `layout` | set/push layouts against a hand-written expected stride table, so a push-constant change cannot silently exceed 128 B (§8.9) |
| `barrier` | the ledger never records the same transition twice in a frame (§8.5); the queue-family transfer pair is symmetric |
| `upload` | row padding for 3×RGB and 1×RGBA at odd widths (the 4-byte rule, §8.10) |
| `gltf` | parse a checked-in 2 KB `.glb` fixture: node TRS, one skin, one animated channel, `alphaMode: MASK`; a truncated file is `Malformed`, not a crash |
| `scene` | frustum cull accepts/rejects a known AABB set; sort produces a stable, expected bucket order; a hidden subtree skips its children |
| `camera` | `pick_ray` at the four viewport corners hits the four expected frustum corners; pitch clamp |
| `collision` | ray/AABB slab edge cases (origin inside, exactly touching), swept-sphere against one box, `resolve_aabb` axis choice |
| `handles` | generation bump on free; `OutOfHandles` at capacity; a foreign handle is rejected in the debug build |
| `text` | atlas packing does not overlap; a codepoint inserted twice returns the same rect; `measure` of an empty string is zero |
| `spirv table` | the generated table's first word is `0x07230203` and the declared word count matches the bytes (§8.11) — catches a stale build, which is the failure mode of generated data |

### 13.3 Ring 3 — the headless render harness (how a frame gets proven)

`tests/render/harness.dux` opens a device with **no window and no surface**, creates an offscreen
target, runs a scene, submits, waits, and reads back. This is the same code path a shipped frame
takes, minus the swapchain, which is exactly why it is worth having: it is the reason "no display
server on this box" (§3) has never once blocked a milestone.

```
tests/render/case_triangle.dux    → 64×64, clear + one draw; assert the centre pixel is the
                                     expected colour and a corner pixel is the clear colour
tests/render/case_cull.dux        → two boxes, camera aimed at one; assert draws==1 in stats()
tests/render/case_shadow.dux      → a lit cube on a plane; assert the shadowed region is darker
                                     than the lit region by a margin, not a golden equality
tests/render/case_text.dux        → "ABC" at 32 px; assert the ink coverage is in a range
```

Golden images exist but are used loosely: `stb_image_write` dumps a PNG, and the diff is
"per-channel mean absolute error < ε" rather than byte equality, because a Mesa upgrade changes
filtering and a byte-diff golden becomes a maintenance chore that teaches people to regenerate
them without looking. Assertions on *statistic* (mean luminance in a region, pixel counts, a
depth-range check) are the durable form and they are the default.

Three rules: validation layers on for every render case, with the stderr grepped for
`Validation` and a hit being a failure (§8.15); no test leaves a handle alive, checked at
`close()`; and every case prints its own `key=value` stats so a failure in CI says what the frame
did, not only that it differed.

### 13.4 The leak gate

`duxc test` already reports leaks in its verdict. xudlib adds the layer above: each handle table
and each allocator block reports live counts at teardown, and `tests/leak_gate.dux` asserts the
whole set is zero after a load/play/unload cycle. This is the test that keeps §4.5's tables honest
and it is the one that fails loudest during development, which is the point.

### 13.5 Examples as tests, and tests as documentation

Each of the 24 examples ported from xudlibc (§9.4) has a `--headless` flag added by the harness:
it renders one frame to `out/<name>.png`, prints the stats line, and exits 0. That makes the
example list also be the smoke-test list, and it means a PR that breaks text rendering breaks
`examples/hello_font.dux --headless`, which is a reviewable failure. The interactive path (a real
window) is exercised by a human; `ADMIN.md` asks for a session so that this is possible, and until
it exists the headless path is the one that carries the design.

---

## 14. Budgets (so "powerful" means something)

Numbers to hold in review, measured where this box can measure (headless, llvmpipe = correctness
only) and on real hardware later (`ADMIN.md`).

| Budget | v1 target | How it is checked |
|---|---|---|
| Door-1 CPU per frame, 2 000 visible objects | < 1.5 ms | `g.stats()` CPU ms in an example that spawns 2 000 nodes |
| Draw calls | ≤ 1 per `(pipeline, vbo, material)` run; a 2 000-cube static scene ≤ 8 | `stats().draws` |
| Pipelines | 0 created after frame 3 of any example | `stats().pipelines_created_this_frame` |
| Per-frame host allocations | 0 outside the frame arena | debug counter on the persistent allocator |
| `vkCmd*` calls per frame, 1 000 draws | ≤ 1 000 binds + 1 000 draws + one barrier per pass transition | debug counters, overlay |
| Staging bytes per frame | ≤ 8 MiB steady state, and 0 in a steady scene | `stats().staging` |
| Texture upload, 1024² RGBA with mips | ≤ 6 ms including `vkCmdGenerateMipmaps` | timing in the load path |
| Engine binary (release, with the SPIR-V table) | ≤ 1.5 MiB | CI size check |
| Startup to first frame, warm cache | ≤ 150 ms | harness timestamp |
| Shader variants | ≤ 24 pipelines warm for the example set | `xud-inspect` pipeline cache dump |

The three that shape design decisions are already visible above: the pipeline budget is why the
vertex layout is frozen (§8.10) and specialisation constants exist (§8.11); the allocation budget
is why the frame arena exists (§4.2); the draw-call budget is why instancing is in §10.3 rather
than "later".

---

## 15. What xudlib needs from duxlang (measured on this box)

`AGENTS.md`: if Dux lacks a feature or has a bug, fix it in duxlang first. This section is that
queue, ordered by what it unblocks, and it is written from probes run here — each "evidence" cell is
a command whose output is in Appendix A. Dux is at M8 with cinterop, `dux test`, `dux fmt`,
`dux cimports` and `[deps]` working; what follows is the residue that stands between this design
and code.

| # | Gap | Evidence on this box | Blocks | Fix in duxlang | Severity |
|---|---|---|---|---|---|
| **L-1** | **No bitwise operators.** `\|`, `&`, `^`, `<<`, `>>`, `~` do not parse | `x := t.a \| t.b` → `E0008: this statement must be ended before '\|'`; `1 << 3` → `E0005: expected an expression, found '<'` | every `Vk*Flags` argument: image usage, buffer usage, access/stage masks, component swizzles, stencil masks, the whole of §8.4–§8.9 | integer-typed operators with the usual precedence, plus `~`, and `\|` / `&` usable in a struct literal. `checked_shl/shr/rotl/rotr` are **not** a substitute: they read as function calls and the Vulkan calls want a value | **Blocker.** Nothing in door 2 can be written. Workaround today: a `static inline` C shim per flag combination, which turns the engine into a C flag farm and is not a viable architecture |
| **L-2** | **No C unions** in the importer | `cimports vulkan/vulkan.h`: 15 declarations skipped with "unions are still waiting"; `VkClearValue`, `VkClearColorValue` and therefore `VkRenderingAttachmentInfo`, `VkWriteDescriptorSet`, `VkDescriptorImageInfo`-carrying writes do not cross | clearing an attachment, i.e. **every pass** (§8.6), and every descriptor write (§8.9) | `union` in the importer: an anonymous union becomes a struct with the largest member's size/align plus `as_<member>` accessors; a named union becomes a record wrapping it. Layout must match C exactly (the record-layout probe in A shows the compiler already gets this right for structs) | **Blocker.** Workaround: `src/vk/render_shim.h` (§8.6), acceptable for M1–M2, deleted when L-2 lands |
| **L-3** | **No function-pointer typedefs, no C callbacks** | a 6-line header (`typedef int (*CbInt)(int); static inline int call_it(CbInt f, int x)`) yields *two* skips: `CbInt` → "the typedef's target has no Dux shape", `call_it` → "the signature has no Dux spelling"; and `&my_fn as rawptr` → `E0201: cannot 'as' a 'fn(i32) -> i32' into a 'rawptr'`. Vulkan's 1 812 skips are the same shape at scale, among them every `PFN_vk*`, `vkGetInstanceProcAddr`, `vkGetDeviceProcAddr` | proc-address loading (§8.2), the debug messenger (§8.15), debug object names, GLFW key/mouse/resize callbacks (§7), `miniaudio` streaming (§12), `vkDeferredHostOperations` for ray tracing (§8.16), `cgltf_set_allocator` (§9.2) | import `PFN_*` as a Dux `fn` type; allow `fn` ↔ `rawptr` conversions both ways; `fn` values callable through a loaded table. `#[no_context]` already makes a Dux `fn` C-ABI-clean, so the calling-convention half is done — it is the *type* and the *cast* that are missing | **Major.** Everything it blocks has a workaround; the workarounds are why v1 has no debug messenger and polls instead of subscribing |
| **L-4** | **No `pub` / visibility.** Every declaration in a package is visible | no `pub` keyword in `duxc`; the doc's door-1/door-2 boundary is therefore a directory convention (§4.3) | the door-2 guarantee is documentation, not enforcement: a game can `import "xud/gfx"` and reach into the allocator | `pub` on items, or package-private-by-default with `#[package]` escape hatch | **Major for API hygiene**, none for function. `[Q-05]` asks whether it gates v1 |
| **L-5** | **No `const`/`global` arrays** | `const A: [u32; 3] = &[1,2,3]` → `E0201: expected '[u32]', found '[]i32'`; a top-level `global` array fails to parse (the parse error is confusing, which is its own bug) | a generated SPIR-V table in Dux (§8.11 option 1), compile-only data tables (sin tables, the default font's glyph bitmaps §11, the packed stat strings) | fixed-size arrays as `const`/`global` with an array-literal initialiser; a byte-string literal form so a generator can emit `#[0x00, 0x01, …]` without 4 000 `u8` tokens | **Major.** Workaround today: the generated-C-header route (§8.11 option 3), which is proven and is what v1 uses |
| **L-6** | **No `#[repr(C)]` / explicit layout attributes** | layout is already C-compatible (probe: `c size=40 off_d=16 off_e=24` matches C exactly) — there is just no way to *say* so, and no way to ask for alignment | §6's `Mat4` uniform arrays want `align 16`; a reader cannot tell which records are ABI-bound and which are free to reorder | `#[repr(C)]` and `#[align(N)]` as a promise from the compiler, checked by a static assert against C | **Minor.** A test in §13.2 pins the layouts; this makes the promise explicit |
| **L-7** | **No SIMD / vector types** | `std/math` is `sqrtf`-per-function; no `f32x4`; no `-msimd` switch to make codegen deterministic | a fast `Mat4`/`Vec3` (§6) and the cull inner loop (§10.3) — both are scalar today and both are within budget at 2 000 objects | `f32x4`/`i32x4` with splat/swizzle/arith, and a documented deterministic fallback so golden tests stay stable | **Later.** Correctness first; §14's budgets are met scalar |
| **L-8** | **Stdlib has no `fs`, `time`, `threads`** | `ls ~/repos/duxlang/std`: `ascii automem bigint cstrings c datetime hashmaps lists math rand strings unicode` (no fs/time/threads) | §9.5's file reading, §7's clock, §8.14's workers — all hand-rolled on libc through cinterop | `std/fs` (`read`, `write`, `exists`, `join`, `cwd`, `exe_dir`), `std/time` (monotonic + wall), `std/threads` (spawn, channels or scoped threads). Until then `ADMIN.md` should note that `DUX_STDLIB` must be set, because a missing stdlib is a confusing error | **Major ergonomics**, not a blocker: the libc path works and is documented in §9.5 |
| **L-9** | **Pointer/slice ergonomics, and one precedence bug** | `slice.data` → `E0007: reading '.data' on a '[]i32' is not supported by this compiler build yet`; `ptr.offset(n)` → `E0007`, same wording (use `ptr + n`, verified: `*(p + 2)` reads the right element); `&x as T` parses as `&(x as T)`, so a pointer cast needs the address bound to a name first | every call that hands a `[]u8` to `vkCmdCopyBuffer`/`fread` (§9.5); §8.2's proc table casts | add `.data`/`.ptr()` on slices, `.offset(n)` on pointers, and fix `&expr as T` precedence (the parse should be `(&expr) as T`) | **Annoyance + one real bug.** The precedence one surprises every C programmer who reads this design and writes §8.2's code; it is the kind of thing AGENTS.md wants fixed in duxlang first |
| **L-10** | **Formatting and diagnostic gaps** | `println("n={}", 42)` → `E0007: extra arguments to a plain string (holes `$"{}"` take them) is not supported by this compiler build yet` — holes need `$".."`; `println!("x")` (the Rust habit) → `E0008: this statement must be ended before '!'`, which reads like a missing semicolon and is really "`!` is not call syntax" — the same costume `x \| y` wears in L-1, where a missing operator is reported as a missing statement terminator; `Ok([])` in a `Result<[]u8, _>` → `E0201: expected '[]u8', found '[<opaque>]'`. (`bool` **does** print in a `$"{}"` hole — `flag=true` — an earlier probe of mine read the plain-string error and misreported it as a `bool` gap, which is the kind of thing this table must not get wrong) | the stats/overlay strings (§8.15, §11) are all built with `$".."`; there is no macro syntax anywhere, so every convenience in the engine is an ordinary function | allow arguments on a plain string; infer an empty array literal from the expected type; let an unrecognised infix operator be reported as itself | **Annoyance**, except the diagnostics: `x \| y` and `println!` both send a newcomer to the wrong line |
| **L-11** | **`?` exists but cannot change error type** | `v := inner()?` works in a `Result` function (and on an `Option` in an `Option` function); `inner()?` where `inner` fails with `A` inside a function returning `Result<_, B>` → `E0201: '?' hands back an error of type 'A', but this function returns 'B'` | the engine has many error types (`LoadError`, `VkError`, `Unsupported`) and one door-1 `Error`; every rung between them hand-writes a `match` whose only job is to rename the error | a `From`-like coercion for `?`, or an explicit `impl From<A, B>` the sugar can find | **Nice to have.** The boilerplate is loud but it is ten lines per boundary, and door 1's surface stays a single `Error` either way |
| **L-12** | **No operator overloading** | no `impl Add` equivalent in `docs/status.md` or `DESIGN.md` | `a * b` for `Mat4`, `+` for `Vec3` (§6, `[Q-04]`) | overloading on record types with a fixed operator set | **Not needed.** §6 argues method style is fine forever |
| **L-13** | **Importer gaps around typedefs, macros and generic element types** | `new(vk.VkInstance)` → ``E0201: `new` wants a type to allocate, and this is a value`` (a handle typedef crosses as a *value*, so it cannot name a type); `make(vk.VkPhysicalDevice, 1)` → the same; `make(Option<rawptr>, 1)` → `E0005: expected an expression, found ','` (no generic type in that position); `vk.VK_API_VERSION_1_3` → `E0110: 'vk' is not declared in this scope` (a function-like macro does not fold, and the message blames the namespace instead of the macro) | every handle array — physical devices, swapchain images, query pools — needs a hand-written `Option<rawptr>` local instead of a slice; `VK_API_VERSION_1_3` and every `VK_MAKE_*` constant has to be a decimal literal (`4206592` in §8.2b) or a `static inline` in a C header | cross an opaque handle typedef as a type alias so `new`/`make` accept it; accept a generic type as `make`'s first argument; fold function-like macros whose body is a constant expression, or at least name the macro in the error | **Major ergonomics, no blocker.** Two extra lines per handle array and one magic number per version constant — cheap to work around, expensive to keep forever |

Two things this list does **not** contain, and that is the good news a design document should
record: **no allocation-model gap** (Dux already has contexts, arenas, `free`, and a debug allocator
that catches leaks, which is the whole §4.2 frame model), and **no module-system gap** (`[deps]` +
`import "xud/game"` works across directories today, verified). The blockers are all in the
C-interop and expression surface — narrow, well-specified, and each one testable in duxlang's own
suite without a GPU.

The order xudlib should push for: **L-1 → L-2 → L-9(bug) → L-5 → L-3 → L-4 → L-8 → L-6 →
L-10 → L-11 → L-13 → L-7 → L-12.**
---

## 16. Milestones

Each milestone ends with something a person can run and a test that proves it. The "language gate"
column is what AGENTS.md forces: when the gate is not open, the milestone either works around it
(the workaround is written above, in the section it affects) or it waits.

| # | Milestone | Ships | Language gate | Proof |
|---|---|---|---|---|
| **M0** | Skeleton that builds | `dux.mod`, the §5 tree, `xud/math` + tests, `shaders/build.sh`, CI running the §13.1 gate | none | `duxc test` green, `xud-shaders` builds and `spirv-val` passes |
| **M1** | A device, a target, a triangle | `src/vk/{instance,device,swapchain,cmd,alloc}.dux` (thin), one offscreen target, one draw, readback to a PNG | L-1, L-2 (shimmed: `render_shim.h`, C flag helpers) | `tests/render/case_triangle.dux`: centre pixel is red, corner is the clear colour, no `Validation` in stderr |
| **M2** | Window and swapchain | GLFW platform, surface, swapchain, resize, `should_close`, the §4.2 frame loop | L-3 (poll instead of callbacks) | `examples/hello_window.dux`; on a box with no display, the headless variant proves the same code path minus the surface |
| **M3** | Door 1 exists | `xud/game`, `xud/shapes`, `xud/camera`, `xud/math`, depth, MSAA, the frame arena, the overlay | L-1 (real flags — M1's shim deleted) | **§1's anchor sample compiles and runs unchanged.** `case_cull.dux` green |
| **M4** | Materials and lights | PBR + unlit, 1 directional + 64 point + 16 spot, 2-cascade CSM, HDR target, tonemap | none | `case_shadow.dux` green; `examples/models_lighting.dux` |
| **M5** | Assets | `cgltf` + `stb_image`, the asset cache, `model.load`, textures with mips, the pipeline cache blob | L-5 optional (C-header SPIR-V already works) | `examples/hello_model.dux`, `examples/hello_textured_model.dux`; `gltf` fixtures green |
| **M6** | Skinning and animation | joints in a storage buffer, skinning VS, sampler/step/linear animation | none | a `hello_model` variant whose vertex moves between frames, asserted by pixel diff |
| **M7** | The post chain and text | bloom, FXAA, render-to-texture targets, `xud/text`, the overlay's full stat line | none | `case_text.dux`, `core_rendertarget` ported headless |
| **M8** | Door 2 made public | `xud/gfx` + `xud/pass` documented, user passes inserted, `gfx.*` raw recording, `xud-inspect` | L-3 (debug names) | an example that records its own pass, reviewed against §8.12's rules |
| **M9** | Input, audio, polish | `xud/input` complete, `miniaudio`, spatial sound, screenshots, `--headless` on all examples | L-3 (streaming callback) | the ported example set from xudlibc runs; leak gate zero; §14 budgets measured |

Then 1.0 is: all 24 xudlibc examples ported or explicitly dropped with a reason, the §14 budgets
met on one real GPU, `DESIGN.md`'s ⚑ marks gone because L-1/L-2/L-3 landed, and the anchor sample
still the first thing a new user types.

---

## 17. Open questions — grill me

Every one of these is a decision the document cannot make alone, with the default the doc assumes
if the answer is "you choose". They are in the order that would change the design most.

| # | Question | Why it matters | Default if unanswered |
|---|---|---|---|
| **[Q-01]** | **Is xudlib independent of xudlibc, or does it replace it?** D1 says: no link, no wrap, xudlibc stays the C teaching library and the API-shape reference. The alternative — a C core shared by both — is a different document. | It decides whether the whole backend is written in Dux (this document) or in C behind a Dux facade | D1 as written: independent, sharing decisions and examples only |
| **[Q-02]** | **Which door is the priority for the first release?** Door 1 complete and door 2 "present but undocumented", or both public at once? M3 (door 1 usable) and M8 (door 2 public) are 5 milestones apart on purpose | A door-2-first plan would need L-1/L-2/L-3 landed before any game runs | Door 1 first, door 2 documented by M8 |
| **[Q-03]** | **How much duxlang work do you want me to do, and in what order?** §15's order (L-1 → L-2 → L-9bug → L-5 → L-3) is xudlib-centric. L-1 (bitwise ops) is a compiler-wide feature whose precedence and typing you would have to bless | AGENTS.md makes duxlang the place to fix gaps, so this is a scope question about *your* language roadmap vs *this* engine's schedule | I implement L-1 and L-2 in duxlang first, with tests in duxlang's suite, and keep working around them in xudlib only until they land |
| **[Q-04]** | **Methods forever, or fund operator overloading (L-12)?** §6 chose `a.cross(b)`, `m.point(v)`, `mat.mul(other)` | It is the difference between `Vec3` code that reads like raylib and code that reads like a shader | Method style, permanently |
| **[Q-05]** | **Is `pub` (L-4) a prerequisite for v1?** Without it the door-1/door-2 boundary is a directory convention plus review | If yes, M1 does not start until duxlang grows visibility | Not a prerequisite; directory convention + a `xud/` grep gate in CI |
| **[Q-06]** | **Light ambition:** 1 directional + 64 point + 16 spot forward-clustered (§8.13), or the honest small engine: 1 + 8 + 4 and no clustering? | The big numbers cost a storage buffer, a light-cull path, and shader variants; the small numbers cost a game that cannot light a dungeon | The big numbers, with the cull pass deferred until §14's budget is at risk |
| **[Q-07]** | **Which platform is the floor — Linux/X11, Linux/Wayland, or both?** GLFW picks, and both work in principle, but this box has no display server so neither has been proven here | It decides what "the examples run" means, and whether raw Wayland (§7, Q-09) matters | Both, GLFW-mediated; Wayland-only machines get a documented `GDK_BACKEND`/`WAYLAND_DISPLAY` note |
| **[Q-08]** | **Install the missing single-header libraries, or vendor them under `src/native/`?** Missing today: `cgltf.h`, `miniaudio.h` (`stb_*` are already installed) | Vendoring makes the repo self-contained and reviewable; installing keeps the tree clean and follows the xudlibc pattern | **Vendor** `cgltf.h` + `miniaudio.h` under `src/native/` with their license headers, and `ADMIN.md` asks for the packages anyway so the choice stays open |
| **[Q-09]** | **Raw Wayland later, or never?** GLFW gives a surface and 90 % of what is needed; the other 10 % is fractional scale, HDR/DRM formats, and IME | A second platform backend is a project | Never in v1; revisit when a game needs what GLFW will not expose |
| **[Q-10]** | **Where do SPIR-V bytes live: generated C header (works today), generated Dux table (needs L-5), or a directory loaded at run time?** | Binary layout, "one binary" packaging, and whether `assets/` must ship with a game | Generated C header for v1 (§8.11 option 3), Dux table when L-5 lands, directory as a debug override |
| **[Q-11]** | **How eager is the pipeline cache?** Fully lazy (hitch on first sight of a material), or warm-from-manifest at load (slower start, no hitch)? | It is the difference between "the game stutters when the first orc appears" and "the game takes 400 ms longer to start" | Lazy in v1 + the overlay's `pipelines created this frame` line so the symptom is visible; warm-from-manifest behind a door-1 flag |
| **[Q-12]** | **Is the pass set in §8.12 the right v1 set** — shadow, main+resolve, bloom ×2, tonemap, overlay — **or is bloom cut** so the frame is shadow, main, tonemap, overlay? | Three passes and two mip chains is the bulk of the post code; cutting bloom removes ~600 lines and an HDR-format argument | Keep bloom; it is the cheapest visible win a 3D engine gets |
| **[Q-13]** | **Confirm ray tracing, mesh shaders, deferred and GI are out of v1** (§8.16), or name the milestone where one becomes in scope | xudlibc's roadmap puts RT last with "most memory, most new code"; if you want it early, §8.9's descriptor plan and §8.12's pass list change now | Out of v1, designed-for per §8.16's table |
| **[Q-14]** | **`VK_KHR_descriptor_buffer`: adopt when it is core/promoted, or stay with descriptor sets?** | Bindless-by-address would delete §8.9's set 0 and §8.10's buffer binding, which is a lot of the engine's middle | Descriptor sets in v1; revisit at 1.4+ with the extension widespread |
| **[Q-15]** | **`u32` indices always, or `u16` when a mesh fits?** (§8.10) | `u16` halves index bandwidth for the 90 % of meshes under 65 k vertices, at the cost of a second pipeline-adjacent fact (index type) in the vertex-layout key | `u32` in v1; `u16` as a `mesh.set_index_format` opt-in once §14's budget shows index bandwidth mattering |
| **[Q-16]** | **How far does text have to go?** §11 is ASCII+BMP, no shaping, no bidi, no fallback fonts. Real shaping is HarfBuzz (C, but big) or a font atlas from a tool | Localisation is a product decision, not an engine one | ASCII + Latin-1 in v1, an explicit `xud/text/shaping` later item; `[ADMIN.md]` note if you want HarfBuzz now |
| **[Q-17]** | **Is the loop contract in §4.2 right — `begin_frame()`/`end_frame(cam)`, with the arena rebinding that implies?** Alternatives: a closure taking a closure (`g.frame(dt, body)`), or the calls spread out (`g.begin(); …; g.submit()`). | It is the one API decision every user touches 60 times a second, and the arena semantics are invisible until they bite | The two-call form, plus `g.frame(dt, body)` as sugar for people who prefer it |
| **[Q-18]** | **Does the engine own `main`?** `game.start(..)` inside the user's `main` (this doc) vs the engine's `run(desc, callbacks)` owning it | Callback style is easier to teach and harder to grow (state has to live in a captured record); explicit `main` is what L-3's missing callbacks force anyway | Explicit `main`, `game.start` in it |
| **[Q-19]** | **Audio in v1, and `miniaudio` vendored?** (§12) | It is one milestone of the nine and the only one with a hard language dependency (streaming callback) | Yes, M9, miniaudio vendored; streaming waits for L-3 |
| **[Q-20]** | **No immediate-mode UI (§11) — confirmed?** A stat line and a HUD are covered; a widget toolkit is not | ImGui is C++, which the interop rules exclude; a Dux-native widget layer is a project | Confirmed no; `xud/ui` is a post-1.0 conversation |
| **[Q-21]** | **Screenshots and golden images: checked into git, or generated on demand?** | Goldens in git make CI diffable and make every visual change a reviewable diff — and they also make a Mesa upgrade a 40-file commit | Generated on demand + statistical assertions (§13.3); 6 small goldens checked in as fixtures |
| **[Q-22]** | **Versioning: does door 1 freeze at 1.0 while door 2 keeps moving?** | Door 2 exposes Vulkan, and Vulkan grows; door 1 must not churn | Door 1 frozen at 1.0 (additive only), door 2 additive-with-deprecation, both documented per release |

Three questions the document answers without asking, so you can overrule them if the answer is
wrong: there is no editor (`todo.md` says so); there is no 2D path; and `llvmpipe` is an accepted
test target rather than a supported "low spec" — the §14 budgets are never claimed against it.

---

## 18. Decision log

| # | Decision | Because |
|---|---|---|
| D1 | xudlib does not link, include or wrap xudlibc | §2 |
| D2 | Vulkan 1.3 floor, no 1.1/1.2 path, no OpenGL fallback | dynamic rendering + sync2 are what make the backend small |
| D3 | Dynamic rendering everywhere; no `VkRenderPass`/`VkFramebuffer` | §8.6 |
| D4 | Direct loader entry points in v1; no volk, no hand-written dispatch table | L-3 is not landed; one less thing to be wrong about (§8.2) |
| D5 | GLFW as the v1 platform layer, behind a `platform.Backend` seam | installed, verified working from Dux, gives the surface for free |
| D6 | Headless is a first-class platform backend | §1's fourth rule, §13.3, and a laptop with no display server |
| D7 | Own memory management (dedicated / pool / staging ring / readback ring), no VMA | VMA is C++; the allocator is testable without a device (§8.7, §13.2) |
| D8 | Handles are `{index, generation, kind}` with fixed table capacities | §4.5 |
| D9 | Frame-scoped arena rebound into `context` between `begin_frame`/`end_frame` | §4.2, and the only allocation model that makes door 1 simple |
| D10 | Three descriptor sets; per-draw data in 96 B of push constants | §8.9 |
| D11 | One interleaved vertex layout, `u32` indices | pipeline-count budget (§8.10, §14) |
| D12 | GLSL 450 AOT via `glslangValidator`; bindings declared in Dux, no `spirv-reflect` | §8.11 |
| D13 | SPIR-V embedded via a generated C header until L-5 | §8.11, verified on this box |
| D14 | Right-handed, Y-up, −Z forward, glTF-compatible; the Y-flip lives in the projection matrix | §6 |
| D15 | Metallic-roughness PBR matching glTF 2.0 | the asset format and the engine agree (§8.13) |
| D16 | Single-threaded recording in v1, with the three preparatory rules | §8.14 |
| D17 | `Result` for everything fallible; `panic` only for broken invariants | §4.4 |
| D18 | No ECS; a node tree with a `rawptr` user slot | §10.1 |
| D19 | Collision = shapes, rays, swept sphere; no physics engine | §10.4 |
| D20 | Validation layers on in debug, and a `Validation` string in stderr fails a render test | §8.15 |
| D21 | Golden images are statistical, not byte-exact, with 6 checked-in fixtures | §13.3, `[Q-21]` |
| D22 | Language gaps are fixed in duxlang first (AGENTS.md), and every workaround is named, annotated temporary, and scheduled for deletion | §15 |

---

## 19. Risks, honestly

| Risk | Odds | What it does to the plan | Mitigation already in this design |
|---|---|---|---|
| **L-1 (bitwise ops) takes longer than the engine needs it to** | medium | door 2 cannot be written in Dux; the C-shim workaround becomes permanent and xudlib turns into a C project with Dux on top | M1 proceeds against a flag shim that is explicitly temporary (§8.4), and `[Q-03]` puts the language work first |
| **Unions (L-2) reveal a bigger importer problem** | medium | every clear and every descriptor write needs a shim; door 2's thinness dies | `render_shim.h` is scoped to attachment-info builders only, and one commit deletes it (§8.6) |
| **No callbacks (L-3) means no validation messenger** | high, already true | Vulkan errors are visible only in raw stderr; a barrier bug becomes a 2-hour archaeology dig | CI greps stderr for `Validation` (§8.15); debug labels per pass; the barrier ledger is unit-tested (§13.2) |
| **llvmpipe is the only device here** | certain | §14's numbers are unverifiable on this box, and driver-specific behaviour (MSAA resolve, formats) is untested | golden tests assert statistics, not pixels; every budget says "on one real GPU"; `ADMIN.md` asks for a machine with a GPU and a session |
| **No display server** | certain | M2's interactive path cannot be run by me at all | headless parity for every example (§13.5), plus the `ADMIN.md` request |
| **Dynamic rendering on an older Mesa/loader** | low | a whole milestone's assumptions | 1.3 floor; the loader here reports 1.4.350 and validation is installed |
| **Scope creep toward an editor or a 2D path** | high, forever | the design's simplicity argument evaporates | §1.1's non-goals, `[Q-20]`, and tools-as-CLI-only (§9.4) |
| **Dux's own priorities move away from what a GPU engine needs** | medium | xudlib becomes the language's tail wagging the dog | §15 is written as a *queue with a proposed order*, and every item is defensible without xudlib (bitwise ops, unions, callbacks, `pub` are general-purpose) |
| **The frame arena makes a long-lived allocation look frame-scoped** | medium | a use-after-free that only appears in release | `game.PERSISTENT` is explicit; the debug allocator guards the arena; the leak gate (§13.4) runs on the same code |
| **Pipeline creation hitches look like engine bugs** | medium | user reports of stutter during play | `pipelines created this frame` in the overlay, `[Q-11]`, and the §14 budget that no example creates one after frame 3 |

---

## Appendix A — the probes behind §3 and §15

Every row was run on this box with `DUX_STDLIB=/home/andrew/repos/duxlang` and
`~/repos/duxlang/target/debug/duxc` (the `PATH` `duxc` is a stale M5 build — `ADMIN.md`).

| Probe | Result |
|---|---|
| `v6/v7/v8.dux` — instance probe | `vkCreateInstance=0`, `enumerate=0 devices=1`, `device=llvmpipe (LLVM 23.1.5, 256 bits) type=4 api=4211042`; the six spellings it took are in §8.2b, and the handle/macro gaps it hit are L-13 |
| `new(vk.VkInstance)`, `make(vk.VkPhysicalDevice, 1)`, `make(Option<rawptr>, 1)`, `vk.VK_API_VERSION_1_3` | `` `new` wants a type to allocate, and this is a value`` ×2, `expected an expression, found ','`, and `'vk' is not declared in this scope` — **L-13** |
| `Some(pa as rawptr)` into a `const VkApplicationInfo *` field; `Some(&props.deviceName[0])` + `std/c.to_string` | both compile and print the expected values — §8.2b |
| `cimports` on `#[c_include("vulkan/vulkan.h")]` | 8 787 crossed, 1 812 skipped; reasons: 1 238 "typedef's target has no Dux shape", 349 "variable belongs to one translation unit", 116 "record body stays behind: a field does not cross", 74 "macro does not fold to a constant", 18 "macro body is more than an expression", **15 "unions are still waiting"**, 2 "signature has no Dux spelling"; `VkClearValue`, `VkRenderingAttachmentInfo`, `PFN_vkVoidFunction`, `vkGetInstanceProcAddr` all in the skipped set |
| `vk.dux` instance create/enumerate/destroy against llvmpipe | runs; the device is `llvmpipe (LLVM 23.1.5, 256 bits)` |
| `glfw.dux` `glfwGetCurrentVersion` | prints `3.4.0` — GLFW crosses and runs from Dux |
| record layout vs C (`probe.h`, `static inline` `sizeof`/`_Alignof`/offset) | Dux `[f32; 16]` record: `size=64 align=4`, field order and offsets identical to C |
| struct field `flags: u32`, `x := a \| b` | `E0008: this statement must be ended before '\|'` — **L-1** |
| `T { flags: (1 << 3) }` | `E0005: expected an expression, found '<'` — **L-1** |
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
