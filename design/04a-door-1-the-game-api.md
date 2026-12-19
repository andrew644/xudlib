# xudlib design · §4 Door 1 — the game API: surface, frame contract, naming

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§4 – §4.3**.

## 4. Door 1 — the game API

### 4.1 What it is

Namespace `xud/game` and its friends. One object owns the machine, one loop draws the frame, and
the drawing calls take values. The API deliberately has no state beyond the game handle, so two
games could exist in one process and a test can make one without touching a global.

```dux
import xud.game
import xud.model
import xud.material
import xud.light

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

    for !g.should_close() {
        dt := g.frame_time()
        hero.animate(dt)                       ⚑ vertex skinning is M7; today: rigid nodes only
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
  engine's arena into `context`, so `$"{}"` interpolation, `List.push`, a `Mat4` stack, a glTF
  parse — none of it needs a `free`, and none of it survives the frame. Long-lived data must be
  created before the loop or from a persistent allocator (`game.PERSISTENT`).
- **`end_frame` does not block** except on its own fence. There is no hidden `vkWaitForIdle` and
  there never will be; §14 puts a number on it.

### 4.3 Naming, in one table

| Thing | Rule | Example |
|---|---|---|
| module (file) | `snake_case` path under `xud/`, last segment becomes the namespace | `import xud.render_graph` → `render_graph.add(..)` |
| function | `snake_case` | `game.start`, `model.load`, `tex.upload` |
| type | `PascalCase` | `Game`, `Model`, `Camera`, `Result` |
| field / binding | `snake_case`, `:=` infers, `=` assigns | `frame_time`, `dt := g.frame_time()` |
| constant | `SCREAMING_SNAKE` | `gfx.MAX_LIGHTS`, `math.PI` |
| handle | `PascalCase` + `Handle` | `MeshHandle`, `TexHandle` |
| fallible call | returns `Result<T, E>`; **never** an out-param | `fn load(path: string) -> Result<Model, LoadError>` |
| builder-ish option | method on a pointer receiver, returns nothing | `sun.cast_shadow = true`, `m.set_roughness(0.4)` |

Dux grew visibility in M0 (§15 L-4, R2) and landed it inverted in dux 0.3 — a name is open by
default and `private` is what keeps it in — so from the first engine commit the door-1/door-2
boundary is enforced by the compiler rather than by convention: what is `private` in `src/` is not reachable by
a game. The directory split stays anyway (§5) because it is also the documentation of intent — a
reader should be able to see which modules are the engine's promises without reading attributes.

