# `xud/shapes` — the draw list

**Door 1's geometry as of M4.** Between `g.begin_frame()` and `g.end_frame(cam)` the draw list
is open, and these functions add to it. There is no mesh object, no buffer to keep, no handle
to free: a shape call appends its vertices (already transformed into world space) to the
frame's own arena and notes one record — a bounding box, a color, and where its vertices
start. `end_frame` uploads the arena once, culls the records against the camera's frustum,
and draws what survives. Rebuilding every frame is the design, so a cube that moves is a
`cube` call with a new position, not a transform update.

```dux
g.begin_frame()
shapes.cube(math.vec3(0.0, 1.0, 0.0), 2.0, 2.0, 2.0, math.GOLD)
shapes.grid(100.0, 10.0)
g.end_frame(cam)
```

## Drawing

### `cube`

```dux
fn cube(at: math.Vec3, wide: f32, tall: f32, deep: f32, tone: math.Color)
```

A box centred at `at`, spanning `wide` on X, `tall` on Y, `deep` on Z, filled with `tone`
(linear color; alpha is honored). Thirty-six vertices, twelve triangles, flat-shaded — the
colour rides the HDR frame as a bare, unlit record, so the tone map has the last word on it.
Its AABB takes part in the frame's frustum cull: call it
every frame between `begin_frame` and `end_frame`, wherever the box should be at that instant.

### `grid`

```dux
fn grid(span: f32, step: f32)
```

The floor line: `span / step + 1` lines each way in both directions on Y = 0, centred on the
origin, in a grey chosen to sit under a cube without arguing with it. One record, one draw.
The count is capped at 256 lines per direction, so a tiny `step` draws the largest honest
grid rather than eating the arena. Like `cube`, it is a per-frame call, and it is culled by
its own bounding box — centred at the origin, it appears whenever the ground plane is anywhere
in front of the camera.

## The engine seam

### `bind`

```dux
fn bind(gfx: *core.Gfx, kit: *kit.Kit5, turn: usize)
```

Opens the draw list on the frame slot `turn`, and is called by `xud/game` from `begin_frame`;
games never call it. It is public because any other engine-shaped library that owns a frame
loop owes the same call — that is the seam §4.2 leaves open, and everything in this module
draws into whatever `bind` last named. With no frame bound the shape calls are quiet no-ops,
so a stray `cube` outside a loop cannot corrupt a frame.

## Not yet

`shapes.line`, `shapes.tri`, and `shapes.text` (the §11 overlay's tenant) arrive as their
first callers do; the arena and the cull they would share are already built. The colours
arrive at the HDR frame as bare — glowing — records, so the tone map has the last word on
them; lit materials and per-shape transforms are door-2 territory: `xud/gfx` publishes the
same kit's pieces for anyone who wants them directly.
