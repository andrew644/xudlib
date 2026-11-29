# xudlib design · §8 Door 2: passes, lighting, materials

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§8.12 – §8.13**.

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

Lights are a plain array in a per-frame storage buffer with a used-count, and **the per-tile light
cull is a compute pass inside v1, not a later idea** — ruling R5 picked the big numbers, and 64
point lights evaluated per fragment across an HDR target is exactly the case where an unculled loop
loses the frame budget. The cull pass runs after the depth pre-pass, before opaque draws, into the
cluster grid in descriptor set 2; it is small, it is the first compute code in the engine, and it
gets its own headless test (§13.3). Shadows are 2-cascade CSM with a fixed distribution and PCF
3×3; a light asks for a shadow and the shadow pass builds the map, no user code in between.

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

R5 settled the ambition: the table above **is** the v1 light model — 1 directional, 64 point, 16
spot, clustered — and the cost it buys (the cull pass, the light grid, the shader variants) is in
M5 rather than in a footnote.

