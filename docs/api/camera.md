# `xud/camera` — a record of numbers and the four verbs

**Door 1's camera as of M4.** A `Camera` is numbers — position, angles, frustum
numbers — plus the functions that turn a change into a new view matrix and a new frustum. It
holds no device objects, allocates nothing, and lives happily on the stack; `xud/game` reads its
`view_proj` and `frustum` fields at `end_frame` and asks nothing else of it.

The convention is §6's: right-handed, Y-up, **−Z forward**, glTF-compatible. The projection bakes
the Vulkan depth range and the Y flip, so nothing above this module learns that NDC is upside
down. Pitch is clamped to ±89.9° so no game ships a flip.

```dux
cam := camera.orbit(math.vec3(0.0, 1.0, 0.0), 6.0)
for !g.should_close() {
    dt := g.frame_time()
    cam.turn(0.6, dt)
    g.begin_frame()
    ...
    g.end_frame(cam)
}
```

## Types

### `Camera`

```dux
struct Camera {
    position: math.Vec3,
    yaw: f32,
    pitch: f32,
    fov_y: f32,
    aspect: f32,
    near: f32,
    far: f32,
    target: math.Vec3,
    distance: f32,
    view: math.Mat4,
    proj: math.Mat4,
    view_proj: math.Mat4,
    frustum: math.Frustum,
}
```

Written fields (`yaw`, `pitch`, `fov_y`, `aspect`, `near`, `far`, `position`) are inputs; read
fields (`view`, `proj`, `view_proj`, `frustum`) are what the verbs recompute — call `settle`
after changing an input by hand. An orbit camera also carries `target` and `distance`: the point
it looks around and the radius, with `position` derived from both on every turn. A free camera
(`at_origin`) has `distance` 0 and a `position` that only it moves.

Defaults for the numbers a builder does not set: 60° vertical fov, 1.0 aspect, 0.05 near, 500 far.

### `PITCH_LIMIT`

```dux
const PITCH_LIMIT: f32 = 1.5699
```

89.9° in radians. Every verb that changes pitch clamps to ±this, so a camera can look straight
up or straight down but never through either.

## Building

### `orbit`

```dux
fn orbit(target: math.Vec3, distance: f32) -> Camera
```

A camera that circles `target` from `distance` away, starting at yaw 0.7 and pitch 0.35 radians —
a three-quarter view of whatever it is aimed at. `turn` and `zoom` keep it pinned to the target;
`aim` moves it like a free camera would, target left behind.

### `at_origin`

```dux
fn at_origin(origin: math.Vec3) -> Camera
```

A free camera standing at `origin`, facing −Z, `distance` 0. The verbs spin it in place.

## Driving

### `turn`

```dux
fn turn(self: *Camera, yaw_rate: f32, dt: f32)
```

Spins the yaw by `yaw_rate` radians per second for `dt` seconds — call it once per frame with the
clock and the camera turns at the same speed at any framerate. The yaw wraps at ±π; an orbit
camera slides along its circle, a free camera pivots in place. Pitch is untouched — that is
`tilt`'s verb.

### `aim`

```dux
fn aim(self: *Camera, target: math.Vec3)
```

Points the camera at `target` from wherever it stands, setting yaw and pitch directly. An orbit
camera also slides to keep its distance from its *own* target, which is usually what a
"click a node to focus it" gesture wants.

### `tilt`

```dux
fn tilt(self: *Camera, delta: f32)
```

Adds `delta` radians to the pitch, clamped to ±`PITCH_LIMIT`. The verb is not called `pitch`
because the field already is, and a name should mean one thing.

### `zoom`

```dux
fn zoom(self: *Camera, delta: f32)
```

Adds `delta` to the orbit distance — positive pulls back — clamped to `[0.1, far]`. A free
camera has no distance and answers with doing nothing.

### `fit`

```dux
fn fit(self: *Camera, width: f32, height: f32)
```

Sets the aspect to `width / height` — when the height is worth dividing by — and settles, so a
camera moved by hand since the last frame is rebuilt along with its aspect. `xud/game` calls it
every frame before drawing with the real extent, so a camera that never set an aspect still
projects correctly through a resize.

## The recomputed fields

### `forward`

```dux
fn forward(self) -> math.Vec3
```

The unit vector the camera faces — yaw and pitch read off the sphere — the −Z at rest of the
engine convention. `pick_ray` and every "in front of" test starts here.

### `looking`

```dux
fn looking(self) -> math.Mat4
```

The view matrix alone: `look_at(position, position + forward, +Y)`. The same matrix `settle`
caches in `view`.

### `pivot`

```dux
fn pivot(self: *Camera)
```

Re-derives `position` from `target`, `distance`, and the current angles. A no-op for a free
camera, whose position is its own.

### `settle`

```dux
fn settle(self: *Camera)
```

Re-derives the orbit `position` (a no-op for a free camera) and rebuilds `view`, `proj`,
`view_proj` and `frustum` from the numbers as they now stand. Every verb calls it; a game that
writes the fields by hand — a new `pitch`, a different `far` — calls it once before the frame
ends, and the eye of an orbit camera follows the angles with it.

### `pick_ray`

```dux
fn pick_ray(self: *Camera, px: f32, py: f32, width: f32, height: f32) -> math.Ray
```

A mouse position and the window it sat in, answered as a ray in the world. The pixel is pushed
back through the same `view_proj` that pulled the world onto it, so the ray means exactly what
the eye saw — feed it to `nodes.pick_ray` or to `math.ray_hits_aabb` directly. The camera must
be settled at the window's real extents (`fit`, or `xud/game`'s own end of frame) for the
pixels to mean this window.

### `project`

```dux
fn project(self: *Camera, at: math.Vec3, width: f32, height: f32) -> Option<(f32, f32, f32)>
```

The other direction: a world place answered as `x`, `y` and depth for this window. The depth is
0 at the near plane and 1 at the far, or `-1` when the place lands outside the frame — the
pixels still answer where it would have been, which is what a label tracking an
off-screen node wants. `None` means the place is behind the eye. The projection carries
Vulkan's Y flip, so `y` runs top to bottom as the framebuffer counts it.

`project` and `pick_ray` are exact inverses: project a place, feed its pixels back, and the ray
comes pointing at the place. `xud/game`'s `pick_ray`, `pick_at` and `project` wrap this pair
with the window's own extents and the cursor.

## Not yet

The orthographic builders arrive with the milestone that needs one; the frustum they would
share is already here.
