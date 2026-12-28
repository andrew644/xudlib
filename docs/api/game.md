# `xud/game` — one handle, one loop

**Door 1's top level as of M4.** Everything the engine owns — the window, the instance, the
device, the swapchain, the in-flight wheel, the depth buffer, the shape kit — lives behind a
single `Game` value. A program imports four modules and writes a loop:

```dux
g := game.start("xudlib: spinning cube")
defer g.close()

cam := camera.orbit(math.vec3(0.0, 1.0, 0.0), 6.0)

for !g.should_close() {
    dt := g.frame_time()
    cam.turn(0.6, dt)

    g.begin_frame()
    shapes.cube(math.vec3(0.0, 1.0, 0.0), 2.0, 2.0, 2.0, math.GOLD)
    shapes.grid(100.0, 10.0)
    g.end_frame(cam)
}
```

That is §1's anchor sample, and it runs unchanged. There is no `main`-side init, no device
vocabulary, no error handling on the happy path: `start` panics with a plain sentence if the
window or the device cannot be had, because a game that cannot open a window has nothing left
to do.

## Types

### `Game`

```dux
struct Game { ... }
```

Opaque in practice: its fields name engine parts (`window`, `renderer`, `board`, `shapes_kit`,
and the per-frame bookkeeping) that a game should never touch. Move it by value from
`start`, borrow it for every method, and free it exactly once with `close` — the `defer` in the
sample is the intended pattern, and it tears down in dependency order (device idle, kit,
swapchain, surface, device, window).

## Opening

### `start`

```dux
fn start(title: string) -> Game
```

Opens a 1280x720 window titled `title`, wakes the renderer with validation on, builds the
swapchain and the shape kit against the format the swapchain actually picked, and returns a
game ready for its first `begin_frame`. Two environment variables steer it for CI:
`XUD_HIDDEN` opens the window unmapped and drops to mailbox presenting, and `XUD_FRAMES=n`
makes `should_close` answer true after n presented frames. Fails loudly — a `panic` naming
what stayed shut — if any step cannot be had.

## The loop

### `should_close`

```dux
fn should_close(self: *Game) -> bool
```

True once the window's close button has been pressed (or the platform equivalent), or once
`XUD_FRAMES` frames have been counted. This is the loop condition the anchor sample runs on;
nothing in the engine ever exits your main for you.

### `frame_time`

```dux
fn frame_time(self: *Game) -> f32
```

Seconds between the last two presented frames — the `dt` every rate-based motion should
multiply. The first frame answers 1/60 rather than a stall-sized number. When a frame is
dropped (minimised window, stale swapchain) the clock keeps running, so the next `dt` covers
the gap and motion stays wall-clock honest.

### `begin_frame`

```dux
fn begin_frame(self: *Game)
```

Pumps events, catches resizes (remaking the swapchain and the whole pass graph where the
extent changed), acquires the next image, and opens the frame's lane: the light rig is reset
— `xud/light` statements describe this frame only — and the frame slot for this exact image
is opened for `xud/shapes`. Between this and `end_frame` the draw list is live, and three
frames fill, draw, and present without any CPU-side waiting. If the window is currently
zero-sized (minimised) or the swapchain says *out of date*, the frame is abandoned quietly —
`end_frame` will answer with doing nothing, and the loop simply tries again.

### `end_frame`

```dux
fn end_frame(self: *Game, cam: camera.Camera)
```

Assembles the frame's numbers from `cam` and the light rig — the camera box, the packed rig,
the per-cascade light matrices — and lands them, then records the fixed graph onto the frame's
command buffer: the sun's two shadow sheets (which this frame's shapes cast into), the light-
cull compute, the HDR main pass cleared to the frame's ambient with the shapes drawn inside
it, the tonemap with its bloom chain, and the overlay pass the stat line rides in. Uploads
nothing it does not need: records whose AABB leaves `cam.frustum` are dropped, batched runs
rebind pipelines only when the topology changes, and the camera's `view_proj` rides in push
constants. Then it submits and presents. A stale-swapchain `OUT_OF_DATE`/`SUBOPTIMAL` here
skips the frame quietly; the next `begin_frame` remakes. Settles the input states and updates
the frame clock as it goes, so `frame_time` reads this interval on the next lap.

## The overlay line

Since M8 the loop hangs its own stat line: lines of the plain face at the top-left — `NN FPS`,
the window extent, and the `xud/stats` fields (draws, batches and frames; pipelines total and
born this frame; staging bytes; validation messages; the adapter and its API version) — batched
by `xud/text` and painted in the frame's own overlay pass, over the toned image and after the
shapes. A game draws its own words between `begin_frame` and `end_frame` with
`overlay.text` or `xud/text` directly.

## Frame timing

### `cpu_ns`

```dux
fn cpu_ns(self: *Game) -> u64
```

Nanoseconds the process spent inside `begin_frame` and `end_frame` since the window opened —
the wall clock of the two calls, so it includes any `vkWaitForFences` the engine sat in. Subtract
`waits_ns()` for §14's door-1 CPU figure, and read the difference between two snapshots to cover a
steady run of frames rather than the first few.

### `waits_ns`

```dux
fn waits_ns(self: *Game) -> u64
```

The part of the above the engine surrendered to the GPU: nanos spent inside `vkWaitForFences`.
`frame.waits_ns` is the same tally for code that drives the doors without a `Game`.

## Picking and projecting

The cursor's side of §10.2 and §10.4, with the window's real extents applied. A game picking
against its own boxes or triangles, rather than a node tree, can call `cam.pick_ray` and the
`math` ray tests directly and skip these.

### `extents`

```dux
fn extents(self: *Game) -> (f32, f32)
```

The window's current `width, height` in pixels — the numbers a projection is worth in, for a
game calling `cam.project` or `cam.pick_ray` itself.

### `pick_ray`

```dux
fn pick_ray(self: *Game, cam: camera.Camera) -> math.Ray
```

The cursor's pixel answered as a world ray through `cam`: `cam.pick_ray` after fitting the
camera to this window's extents, so the ray means exactly the pixel the eye saw.

### `pick_at`

```dux
fn pick_at(self: *Game, cam: camera.Camera, root: nodes.Node) -> Option<nodes.Pick>
```

The gesture the picking examples want: the cursor's ray walked against a node tree, nearest
triangle wins (`nodes.pick_ray`). `None` when the cursor points at nothing wearable.

### `project`

```dux
fn project(self: *Game, cam: camera.Camera, at: math.Vec3) -> Option<(f32, f32, f32)>
```

A world place answered as `x, y, depth` pixels of this window — `None` behind the eye, depth
`-1` off the frame's edge — for labels that track a node.

## The ground

### `walk_on`

```dux
fn walk_on(self: *Game, land: *ground.Field)
```

Lay a heightfield under the game (§10.4): `g.ground_y` answers its height from then on. The
field is a view onto heights the game owns, so they must outlive the loop; laying a second
ground replaces the first.

### `ground_y`

```dux
fn ground_y(self: *Game, x: f32, z: f32) -> Option<f32>
```

The bilinear height of the ground laid with `walk_on` — a walking game's feet, the bottom of a
character's box, the place to stand a lamp. `None` when no ground is laid or the place is past
its edge, which is how a game says *still falling* or *off the map* without keeping a copy of
the grid itself. `xud/ground` answers the same question for a field the game has not laid.

## Not yet

`g.clear(color)` will name the clear tone, and `g.pick(px, py)` will arrive with the first
gesture that needs it. The window is fixed at start for M4; `g.set_title`, sizing policy,
and icon data are M5 door polish.
