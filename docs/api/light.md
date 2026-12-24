# `xud/light` — the frame's lights

Door 1's light rig (§8.13): ambient, one directional sun, 64 point lights and 16 spots, stated as
values between `game.begin_frame()` and `game.end_frame(cam)`. The rig is a per-frame list — like
`xud/shapes`, it accumulates into the frame and is uploaded once, into the storage buffer the
shaders read. Nothing here touches Vulkan; a light that is never asked for is never evaluated.

```dux
light.ambient(math.Color { r: 0.05, g: 0.06, b: 0.08, a: 1.0 }, 1.0)
light.directional(math.Color { r: 1.0, g: 0.96, b: 0.9, a: 1.0 }, 3.0, math.vec3(-0.4, -1.0, -0.25))
light.shadows(true)
light.point(math.Color { r: 1.0, g: 0.4, b: 0.1, a: 1.0 }, 12.0, torch, 8.0)
```

The engine calls `reset()` at the top of every frame, so a game that says nothing gets the default
night ambient and no sun. Colours are **linear** (see `math.Color`); gains multiply them before
they reach a shader.

## Types

### `MAX_POINTS`

```dux
const MAX_POINTS: usize = 64
```

How many point lights a frame may ask for (ruling R5). A `point` call past the sixty-fourth is
dropped rather than dropping the frame; `point_count` tells you how many were taken.

### `MAX_SPOTS`

```dux
const MAX_SPOTS: usize = 16
```

How many spot lights a frame may ask for (R5 again). A `spot` call past the sixteenth is dropped,
the same policy as `MAX_POINTS`.

### `HEADER_WORDS`

```dux
const HEADER_WORDS: usize = 4
```

The float rows that lead the packed upload buffer: the point count and the spot count ride in the
first two, the last two are reserved. Light rows start after it, so door 2 can find them without
knowing anything else about the layout.

### `POINT_WORDS`

```dux
const POINT_WORDS: usize = 8
```

The size of one packed point row, in floats: position and range, then colour and gain. The row is
two `vec4`s in the shader's storage buffer, so a `vec4` access never straddles two lights.

### `SPOT_WORDS`

```dux
const SPOT_WORDS: usize = 16
```

The size of one packed spot row, in floats: position and range, aim, the cone cosines, then colour
and gain — four `vec4`s. The cone is stored as cosines because a fragment compares cosines, never
angles.

### `BUFFER_WORDS`

```dux
const BUFFER_WORDS: usize = HEADER_WORDS + MAX_POINTS * POINT_WORDS + MAX_SPOTS * SPOT_WORDS
```

How many floats the whole rig packs into — the header plus every slot the limits allow. The upload
buffer is sized from this, full stop: a frame with one light uploads the same bytes as one with
eighty, which is what lets the buffer be fixed.

### `BUFFER_BYTES`

```dux
const BUFFER_BYTES: usize = BUFFER_WORDS * 4
```

`BUFFER_WORDS` in bytes, for whoever creates the storage buffer. Fixed size means the buffer is
made once and survives resize, so the budget for a frame's lights is known at startup.

### `Sun`

```dux
struct Sun {
    color: math.Color,
    gain: f32,
    direction: math.Vec3,
    casts_shadow: bool,
}
```

The frame's directional light as `sun` hands it back: a linear colour, a gain, the direction the
light travels (unit length, pointing at the scene), and whether it asked for a shadow map. It is a
copy — changing one changes the copy, not the frame's rig; call `directional` again instead.

## Verbs

### `reset`

```dux
fn reset()
```

Empties the rig: no points, no spots, no sun, and ambient back to the default night. The engine
calls this inside `game.begin_frame`; a program driving door 2 directly calls it once per frame
before adding lights. Idempotent, allocates nothing, never fails.

### `ambient`

```dux
fn ambient(tone: math.Color, gain: f32)
```

Sets the flat sky term every fragment sees, overwriting the default. One ambient per frame (last
call wins) because there is one ambient slot in the shader's uniform block; a later IBL cubemap
will take its place without changing this call's shape.

### `directional`

```dux
fn directional(tone: math.Color, gain: f32, dir: math.Vec3)
```

The sun: one per frame, last call wins. `dir` is the direction the light travels — the vector from
sky towards ground — and it is normalised on the way in, so any non-zero arrow will do. The shadow
flag starts from the current `shadows` setting; calling `shadows` after this changes it too.

### `shadows`

```dux
fn shadows(on: bool)
```

Asks the frame's sun to cast a shadow map, reaching a sun already risen earlier in the frame as
well as one called for later. Without it the sun lights but never darkens. The map is 2-cascade
CSM built by the engine's shadow pass (§8.12); no user code sits between the ask and the map.

### `point`

```dux
fn point(tone: math.Color, gain: f32, at: math.Vec3, reach: f32)
```

A bulb: light at `at`, dead at `reach` — the radius where its contribution is cut to zero, which
is also what the cluster cull uses to decide which tiles it lands in. Gains past a bright bulb are
honest in an HDR target; beyond `MAX_POINTS` the call is dropped on the floor.

### `spot`

```dux
fn spot(tone: math.Color, gain: f32, at: math.Vec3, dir: math.Vec3, inner: f32, outer: f32, reach: f32)
```

A cone: position, aim (normalised on the way in), `inner` and `outer` as **half-angles in radians**
— full brightness inside `inner`, fading to nothing at `outer` — and a range, dead like a point's.
Stored as cosines for the fragment's sake; `outer` beyond `acos(-1)` would fold the cone inside
out, so keep it under that.

### `packed`

```dux
fn packed() -> []f32
```

The whole rig as the upload buffer's bytes want them: header, then `MAX_POINTS` point rows, then
`MAX_SPOTS` spot rows, exactly the `BUFFER_BYTES` the storage buffer carries. The slice borrows the
module's own table — read it before the next light call, and never free it. This is the handoff
door 2's frame upload reads; nothing else needs to know the layout.

### `point_count`

```dux
fn point_count() -> usize
```

How many point lights the frame asked for, after any overflow was turned away. The cull and the
fragment loop read the same number out of the header; this is the CPU-side mirror of it.

### `spot_count`

```dux
fn spot_count() -> usize
```

How many spot lights the frame asked for, overflow already dropped. Same story as `point_count`,
for the spot rows.

### `sun`

```dux
fn sun() -> Option<Sun>
```

The frame's directional light, or `None` when none was called for. The engine reads it to place
the shadow cascades and to fill the frame uniform block's sun row; a game can read it to light a
lens flare or to know which way is noon.

### `ambient_tone`

```dux
fn ambient_tone() -> math.Color
```

The ambient colour as set — the default night until `ambient` says otherwise. Paired with
`ambient_gain` it is what the shader's ambient uniform is built from.

### `ambient_gain`

```dux
fn ambient_gain() -> f32
```

The multiplier on the ambient colour, 1.0 by default. Kept separate from the colour so a game can
fade the night without recomputing a `Color`, and so the uniform block carries the pair verbatim.
