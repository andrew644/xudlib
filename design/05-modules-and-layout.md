# xudlib design · §5 Modules, repository layout, and how a game sees it

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§5**.

## 5. Modules, repository layout, and how a game sees it

```
xudlib/
  DESIGN.md  design/  todo.md  ADMIN.md  README.md  LICENSE.md  dux.mod
  xud/                     # ← the engine's public surface; `import xud.<name>`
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
  docs/api/                # the published API reference — one page per xud module, and the
                           # module table ring 4 checks against (AGENTS.md: no comments in code)
  tools/                   # later: import, cook, shader build (§9.4) — CLI, never a GUI
```

Dependency direction is one-way: `xud/ → gfx/scene/post/load → vk/ → platform/ + native/`.
**`src/vk/` is the only code allowed to spell a `Vk*` type**, exactly as `dux_codegen` is the only
crate in duxlang that may touch LLVM. A review can therefore check "is door 1 clean" by grepping.

The engine's manifest, and a game's — both verified on this box. Since dux 0.3 a package
is a name, not a path: every file says its own `package xud.<name>`, and `[deps]` only names
the directories a build scans for those names.

```toml
# xudlib/dux.mod                          #  a game/dux.mod
[package]                                 #  [package]
name = "xudlib"                           #  name = "rogue"
version = "0.1.0"                         #
dux = "0.3"                               #  [deps]
                                          #  xud = "../xudlib"
[deps]                                    #
xud = "xud"                               #  `import xud.game` then compiles.
src = "src"                               #
```

---

