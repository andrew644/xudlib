# xudlib design · §1 Vision

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§1**.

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
- **No ray tracing, no mesh shaders, no deferred G-buffer, no GI in v1.** R6 confirms it; §8.16 is
  the evidence that v1's shapes do not foreclose them.
- **No package registry, no engine-side build system, no code generation step for games.**
  `dux.mod`'s `[deps]` is the dependency mechanism; `duxc` is the build.
- **No `unsafe`-free guarantees theatre.** No borrow checker exists to switch off; the pointer
  types carry what they carry.

---

