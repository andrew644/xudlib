# `xud/math` — the scalar, vector, matrix, and volume shelf

**The whole of door 1's maths (M1).** Everything else in xudlib speaks these types: cameras
carry `Mat4`s, shapes draw with `Vec3`s and `Color`s, the cull walks `AABB`s and `Frustum`s,
the collision maths push `Sphere`s around. The module is pure — no engine, no allocation
policy, no Vulkan — so all of it runs in ring-1 tests with no GPU in sight. Angles are
radians, matrices are column-major and multiply `m * v`, projections map depth to `[0, 1]`
the Vulkan way, and every operation is `f32`.

```dux
eye := math.vec3(0.0, 2.0, 5.0)
view := math.Mat4.look_at(eye, math.Vec3.zero(), math.Vec3.unit_y())
cam := camera.from_view_proj(view.mul(math.Mat4.perspective(math.radians(60.0), 16.0 / 9.0, 0.1, 100.0)))
```

## The scalar shelf

### `PI`

The half-turn, `f32`. `math.PI` for the people who count constants, `math.pi()` for the
people who count calls; they answer with the same digits.

### `TAU`

The full turn, `2 * PI` as `f32`. A wrap of this much angle lands where it started.

### `DEG_PER_RAD`

How many degrees fit in one radian, as a constant. `degrees()` multiplies by it.

### `RAD_PER_DEG`

How many radians fit in one degree, as a constant. `radians()` multiplies by it.

### `pi`

The half-turn as a call. Rounding `pi()` up to `f64` would buy nothing a game can spend.

### `tau`

The full turn as a call: the angle a wrap forgives, the period `sin` and `cos` repeat on.

### `radians`

```dux
fn radians(degrees: f32) -> f32
```

Degrees in, radians out — the only doorway most games ever need for angles.

### `degrees`

```dux
fn degrees(radians: f32) -> f32
```

Radians out to degrees, for the debug line that wants to read `60` and not `1.0472`.

### `sin`

The sine of a radian measure; the Y of a point walked that far around the unit circle.

### `cos`

The cosine of a radian measure; the X of the same walk, a quarter-turn ahead of `sin`.

### `tan`

Sine over cosine. It diverges at the half-turn quarters like any honest tangent.

### `asin`

```dux
fn asin(x: f32) -> f32
```

The angle whose sine is `x`; outside `[-1, 1]` the C library's answer, NaN included.

### `acos`

```dux
fn acos(x: f32) -> f32
```

The angle whose cosine is `x` — the usual way to read a dot product back into an angle.

### `atan2`

```dux
fn atan2(y: f32, x: f32) -> f32
```

The quadrant-aware arctangent: the bearing of `(x, y)` from the +X axis, `(-pi, pi]`.

### `sqrt`

Square root of a non-negative `f32`; pair it with `length_sq` when you can avoid it.

### `pow`

```dux
fn pow(x: f32, y: f32) -> f32
```

`x` raised to `y`, straight off the C `powf`.

### `exp2`

```dux
fn exp2(x: f32) -> f32
```

Two raised to `x` — the curve exposure values and mip levels are counted on.

### `abs`

```dux
fn abs(x: f32) -> f32
```

The size without the sign. `Vec3.abs` does the same per component.

### `floor`

Down to the nearest whole number not greater than `x`, still an `f32`.

### `ceil`

Up to the nearest whole number not less than `x`, still an `f32`.

### `min`

The smaller of two `f32`s. The vector forms `Vec3.min` and `Vec3.max` work per component.

### `max`

The larger of two `f32`s, and the sibling of `min` in every pairwise choice on this shelf.

### `clamp`

```dux
fn clamp(x: f32, low: f32, high: f32) -> f32
```

`x` held inside `[low, high]` — gains, mix levels, and every slider the overlay draws.

### `clamp_i`

```dux
fn clamp_i(x: i32, low: i32, high: i32) -> i32
```

The same held-in promise for whole numbers, for indices that must not walk off an array.

### `lerp`

```dux
fn lerp(a: f32, b: f32, t: f32) -> f32
```

Linear travel from `a` to `b`; `t` is the fraction of the way and is not clamped, because
extrapolating is sometimes exactly what is wanted.

### `smoothstep`

```dux
fn smoothstep(edge0: f32, edge1: f32, x: f32) -> f32
```

The Hermite ease between two edges: flat at both ends, no kink where it starts moving.

### `wrap_angle`

```dux
fn wrap_angle(radians: f32) -> f32
```

Folds any angle into `(-pi, pi]`, so a yaw spun a thousand turns still reads as one.

### `approx`

```dux
fn approx(a: f32, b: f32, epsilon: f32) -> bool
```

Are these two `f32`s within `epsilon` of each other — the equality floats can actually be asked for.

### `approx_default`

```dux
fn approx_default(a: f32, b: f32) -> bool
```

`approx` with the house epsilon, for tests too lazy to argue about how equal equal is.

## The vector shelf

### `Vec2`

Two `f32` components named `x` and `y` — texture coordinates, pointer positions, and the
occasional screen offset. Everything on it is the same arithmetic `Vec3` offers, one short.

### `Vec3`

Three `f32`s named `x`, `y`, `z`: the engine's position, direction, velocity, and extent,
all the same type, all right-handed with +Y up and the camera looking down -Z.

### `UVec3`

Three `u32`s named `x`, `y`, `z` — the extent of an image and nothing else; Vulkan wants
whole unsigned numbers where a `Vec3` would be a type error.

### `IVec3`

Three `i32`s named `x`, `y`, `z` — the signed whole-number triple the swapchain extents and
window sizes answer in.

### `Vec4`

Four `f32`s named `x`, `y`, `z`, `w` — a `Mat4` column, a homogeneous point or direction, a
colour if the mood takes it. `point4` and `direction4` say which of the first two it is.

### `zero`

The all-zeros form of whichever type asks: `Vec2.zero()`, `Vec3.zero()`, `UVec3.zero()`,
`IVec3.zero()`, `Vec4.zero()`, `Mat4.zero()` (all twelve-plus-four words of it). The origin
and the additive identity, depending on which shelf you took it off.

### `new`

The plain constructor for the type asking: `UVec3.new`, `IVec3.new`, `Sphere.new`,
`Capsule.new`, `Ray.new`, `AABB.new`, `Color.new` — fields straight through, no cleverness.

### `splat`

```dux
fn splat(v: f32) -> Vec2 | Vec3
```

The same `v` in every slot of a `Vec2` or `Vec3` — the cube whose extents are one number.

### `add`

Component-wise sum; on `Vec2`, `Vec3`, `Vec4`, and `Color`. Never mutates; returns fresh.

### `sub`

Component-wise difference, same shelf as `add`. The vector from `o` to `self`, read as a displacement.

### `scaled`

Component-wise multiplication by one scalar: stretching a vector, dimming a colour,
shrinking every slot of a `Vec4`. The direction is kept, the length is not.

### `negated`

Every component flipped; on the vectors and on `Quat` (where flipping all four is the same
rotation, which is exactly why `slerp` cares about the sign).

### `dot`

```dux
fn dot(self, o: Vec2 | Vec3 | Vec4 | Quat) -> f32
```

The projection of one onto the other: lengths of like vectors, angles of unit ones, and the
`w` bookkeeping on `Vec4`. On `Quat` it is the four-slot product that `slerp` reads the
angle between rotations through.

### `cross`

The right-handed perpendicular: `Vec3.cross` gives the vector both operands are square to
(the camera basis is built this way), and `Vec2.cross` gives the scalar pseudo-cross that
2D geometry measures turns with.

### `length_sq`

The squared length — the comparison to make before deciding a `sqrt` was ever owed.

### `length`

The Euclidean length of `Vec2`, `Vec3`, `Vec4`, and `Quat`; `sqrt` of the sum of squares.

### `distance`

```dux
fn distance(self, o: Vec2 | Vec3) -> f32
```

How far apart two points are; `distance_sq` on `Vec3` is the same question without the root.

### `normalized`

The same direction at length one. A zero-length vector answers with itself, not with NaN —
a degenerate axis is a bug, but not a division.

### `lerp`

The blended path between two vectors, quaternions, or colours at fraction `t`; the scalar
`lerp` per component, or along the shortest arc for `Quat.lerp`.

### `one`

`Vec3.one()` — the unit cube's extents, the multiplicative identity of `hadamard`.

### `unit_x`

The basis vector `(1, 0, 0)`: right, east, the column a rotation of X goes to.

### `unit_y`

The basis vector `(0, 1, 0)`: up, the default sky, `look_at`'s usual second argument.

### `unit_z`

The basis vector `(0, 0, 1)`: towards the viewer in the right-handed, -Z-looking convention.

### `hadamard`

```dux
fn hadamard(self, o: Vec3) -> Vec3
```

Component-wise multiplication of two vectors — per-axis scaling by another per-axis scale.

### `distance_sq`

```dux
fn distance_sq(self, o: Vec3) -> f32
```

The squared gap between two points, for culls and sorts that only order distances.

### `min`

`Vec3.min(o)` takes the smaller component of each slot — one corner of the union of two boxes.

### `max`

`Vec3.max(o)` takes the larger component of each slot — the opposite corner of the same union.

### `abs`

`Vec3.abs()` — every component made positive, for extents measured from wherever the axis points.

### `flattened`

`Vec3.flattened()` drops Y to zero: the ground-plane shadow of a direction, for yaw-only logic.

### `xy`

The first two components as a `Vec2`, dropping a Z nobody asked for.

### `point4`

```dux
fn point4(self) -> Vec4
```

The same three slots with `w = 1`: a place, which matrices translate.

### `direction4`

```dux
fn direction4(self) -> Vec4
```

The same three slots with `w = 0`: a heading, which matrices refuse to translate.

### `at`

```dux
fn at(self, i: i64) -> f32
```

The component by number: `Vec3.at` reads `x`, `y`, `z`; `Vec4.at` adds `w`; `Mat4.at(r, c)`
reads a row and a column. Out of range reads zero rather than faulting.

### `vec2`

```dux
fn vec2(x: f32, y: f32) -> Vec2
```

The free constructor; `Vec2.splat` and friends do the rest.

### `vec3`

```dux
fn vec3(x: f32, y: f32, z: f32) -> Vec3
```

The spelling every example opens with: `math.vec3(0.0, 1.0, 0.0)`.

### `vec4`

```dux
fn vec4(x: f32, y: f32, z: f32, w: f32) -> Vec4
```

The free four-slot constructor, `from_vec3` without the two-step.

### `from_vec3`

```dux
fn from_vec3(v: Vec3, w: f32) -> Vec4
```

Three slots plus a `w` — the longhand of `point4` and `direction4`.

### `xyz`

The first three slots of a `Vec4` as a `Vec3`: what a projected point was before it had a depth.

## The matrix shelf

`Mat4` is sixteen `f32`s in column-major order — the order `xud/gfx` hands to Vulkan —
multiplying on the left of columns: `view.mul(projection)` and `m.mul(v)`. Depth runs `[0, 1]`,
clip space is `[-w, w]` on X and Y, and Y is flipped on the way to the framebuffer like every
other Vulkan engine.

### `Mat4`

The 4×4 transform: the type cameras carry, shapes compose through, and uniforms ship.

### `identity`

The do-nothing matrix, and `Quat.identity()` the do-nothing rotation — compose them and the
triangle stays exactly where you offended it.

### `translate`

```dux
fn translate(to: Vec3) -> Mat4
```

The shift-by matrix: `to` in the bottom row, and nothing else touched.

### `scaled_by`

```dux
fn scaled_by(scale: Vec3) -> Mat4
```

The per-axis stretch: scale on the diagonal, and points move away from the origin by it.

### `column`

```dux
fn column(self, c: i64) -> Vec3
```

The c-th basis vector: where the X, Y, or Z axis ended up after the transform.

### `point`

```dux
fn point(self, v: Vec3) -> Vec3
```

Transforms a place — the translation applies, because places move.

### `direction`

```dux
fn direction(self, v: Vec3) -> Vec3
```

Transforms a heading — rotation and scale only; the translation is refused, as it should be.

### `project`

```dux
fn project(self, v: Vec4) -> Vec4
```

The matrix on a homogeneous column, division by `w` included: the NDC of a projected vertex
is `project(...).xyz` once `w` has done its dividing.

### `mul`

Matrix-then-matrix composition (`Mat4`, `Quat` — order matters, rightmost acts first) — the
`view.mul(projection)` of every camera in the library.

### `transposed`

Rows and columns swapped — the orientation shaders that multiply rows instead of columns expect.

### `inverted`

The undo matrix as an `Option<Mat4>` (`None` when the determinant is too near zero to
trust), and `Quat.inverted()` the conjugate undo rotation, which is always available.

### `perspective`

```dux
fn perspective(fov_y: f32, aspect: f32, near: f32, far: f32) -> Mat4
```

The camera pyramid: vertical field of view in radians, width over height, and the two clip
planes; maps the near plane to depth zero and the far to one.

### `ortho`

```dux
fn ortho(left: f32, right: f32, bottom: f32, top: f32, near: f32, far: f32) -> Mat4
```

The flat box: no perspective, same depth conventions, and the shadow map's favourite matrix.

### `look_at`

```dux
fn look_at(eye: Vec3, target: Vec3, up: Vec3) -> Mat4
```

The camera placed at `eye` with its nose at `target` and its sky at `up`, looking down -Z;
looking straight along `up` answers with the nearest honest frame instead of a NaN.

### `compose`

```dux
fn compose(pos: Vec3, rot: Quat, scale: Vec3) -> Mat4
```

The TRS assembly: scale first, then rotate, then move — the order every animation is authored in.

### `decompose`

```dux
fn decompose(self) -> (Vec3, Quat, Vec3)
```

A matrix taken apart into position, rotation, and scale — `compose`'s inverse, shears
sacrificed to the nearest rotation.

### `determinant`

The signed volume the matrix does to a unit cube; near zero means the matrix flattened
something and `inverted` will say `None`.

### `cofactor3`

```dux
fn cofactor3(m: Mat4, r: i64, c: i64) -> f32
```

The 3×3 minor with row `r` and column `c` struck out, signed the checkerboard's way — the
gritty arithmetic `inverted` is built from, public because adjugates are occasionally wanted directly.

## The rotation shelf

### `Quat`

Four `f32`s (`x`, `y`, `z`, `w`) for the turn without the gimbal: unit quaternions rotate,
`slerp` interpolates them, and `compose`/`decompose` move them between matrices.

### `from_axis_angle`

```dux
fn from_axis_angle(axis: Vec3, angle: f32) -> f32
```

The turn of `angle` radians about `axis` — the right-hand rule applies, thumb along the axis.

### `from_pitch`

The nose-up turn about X, radians, the shortest way between two cardinals.

### `from_yaw`

The left-right turn about Y — the one first-person cameras keep re-wrapping with `wrap_angle`.

### `from_roll`

The ear-to-ear tilt about Z, completing the euler trio, one axis at a time.

### `from_mat4`

```dux
fn from_mat4(m: Mat4, scale: Vec3) -> Quat
```

The rotation a matrix was carrying, with the known `scale` divided out first — the method of
the matrix's largest diagonal run, no case analysis for the caller.

### `to_mat4`

The rotation as a transform: the unit axes sent where the turn sends them.

### `rotated`

```dux
fn rotated(self, v: Vec3) -> Vec3
```

The vector the rotation carries `v` to — the one-vector form of `to_mat4().direction(v)`.

### `slerp`

```dux
fn slerp(self, o: Quat, t: f32) -> Quat
```

The constant-speed arc between two rotations, taking the short way round (the sign is fixed
up first), for animation that does not stall at the halfway point.

### `safe_length`

```dux
fn safe_length(length: f32) -> f32
```

A length with a floor: zero comes back a hair above zero, which is how every `normalized`
in this module dodges the division by nothing.

## The ray shelf

### `Ray`

An `origin` and a unit `direction`: the line a camera fires and the cull, the picking, and
the sweep all ask their questions along.

### `point_at`

```dux
fn point_at(self, t: f32) -> Vec3
```

The place `t` units along the ray — the hit point every `ray_hit` distance is spent at.

## The volume shelf

### `AABB`

The axis-aligned box by `min` and `max` corner: the bound every shape record carries, every
model ships with, and the frustum cull answers against.

### `F32_MAX`

The largest `f32`, which is what `AABB.empty()` opens its corners at so the first
`include` wins every slot.

### `empty`

The box that contains nothing — min above max — the identity of `merged` and the starting
value of `from_points`.

### `from_center_extents`

```dux
fn from_center_extents(center: Vec3, extents: Vec3) -> AABB
```

The box around a middle with half-sizes out — the shape every collider is authored as.

### `from_points`

The tightest box around a pile of points; the empty pile gives the empty box.

### `include`

```dux
fn include(self: *AABB, p: Vec3)
```

Grow the box until it swallows `p` — the one mutator on this shelf, because bounding boxes
are built in loops.

### `center`

The middle of the box, half-way between its corners on every axis.

### `extents`

The half-sizes: from the centre to each face, per axis — what a collider is measured in.

### `size`

The full widths, `max` minus `min`, twice the extents.

### `merged`

```dux
fn merged(self, o: AABB) -> AABB
```

The smallest box holding both — the union a parent's bound is folded from its children.

### `is_empty`

Whether min ever crossed max: true only for the empty box and its accidents.

### `contains_point`

Is `p` inside (edges count), for whichever type asks — the box tests its own corner, the
sphere and capsule their radius.

### `intersects`

Do two volumes overlap — boxes on the slab test per axis, spheres on their centres and
radii; touching counts as meeting, because a joint in the chain is not yet a gap.

### `ray_hit`

```dux
fn ray_hit(self, ray: Ray) -> Option<f32>
```

Where a ray first touches the volume (boxes by the slab test, spheres by the quadratic,
capsules by the cylinder-and-caps split): the distance is never negative, and a ray
starting inside answers `Some(0.0)` rather than lying about the exit.

### `grown`

```dux
fn grown(self, radius: f32) -> AABB
```

The box padded on every face — the sphere-as-point trick `sweep_sphere` walks the walls with.

### `Sphere`

A `center` and a `radius`: the cheap bound, the broad-phase partner, and the shape a
character controller is swept as.

### `from_aabb`

The sphere around a box — centre to corner as the radius; bigger than the box, never smaller.

### `distance_sq_to`

```dux
fn distance_sq_to(self, p: Vec3) -> f32
```

The squared gap from the surface to `p` — negative inside, which is how the fade volumes read depth.

### `Capsule`

Two endpoints `a`, `b` and a `radius`: the swept sphere, the character, the cheapest shape
that rolls over a step.

### `closest_on_axis`

```dux
fn closest_on_axis(self, p: Vec3) -> Vec3
```

The spine point nearest `p` — the skeleton every capsule test peels off its own radius with.

### `distance_to_point`

```dux
fn distance_to_point(self, p: Vec3) -> f32
```

From the surface to `p`, zero inside: the capsule's radius subtracted from the axis gap.

### `aabb_hits_sphere`

```dux
fn aabb_hits_sphere(box: AABB, ball: Sphere) -> bool
```

Box against sphere by the nearest-point-on-the-box test — the mixed pair broad phase meets
whenever a character (sphere) leans on scenery (boxes).

### `ray_hits_aabb`

```dux
fn ray_hits_aabb(ray: Ray, box: AABB) -> Option<f32>
```

The slab test: the distance along the ray to the box's near face, `0.0` from inside, `None`
for a miss or a box wholly behind. Picking's broad phase — every node piece's world box gets
this before any triangle is asked.

### `slab_ends`

```dux
fn slab_ends(low: f32, high: f32, place: f32, run: f32) -> (f32, f32)
```

One axis of the slab test: where the ray enters and leaves the band, along its own units,
entry first whichever way `run` points. Exported for the ray tests and for anyone writing
their own slab cast against a shape the shelf doesn't carry.

### `ray_hits_sphere`

```dux
fn ray_hits_sphere(ray: Ray, ball: Sphere) -> Option<f32>
```

The quadratic, in the same manner as the box test: the distance to the sphere's near side,
`0.0` from inside, `None` for a graze past it or a ball behind. The ray needs no
normalization; the distance comes back in its units.

### `ray_hits_triangle`

```dux
fn ray_hits_triangle(ray: Ray, a: Vec3, b: Vec3, c: Vec3) -> Option<f32>
```

Möller–Trumbore: the distance to a triangle from either side (geometry is two-sided until
a material says otherwise), or `None` for parallel, missed, and behind.

### `MeshHit`

```dux
struct MeshHit {
    t: f32,
    triangle: usize,
    point: Vec3,
    normal: Vec3,
}
```

What `ray_hits_mesh` found: how far along the ray, which triangle of the mesh (the third corner
of the three the words carry), the world point, and the triangle's face turned to point back at
the ray — the normal a decal or a bounce wants.

### `ray_hits_mesh`

```dux
fn ray_hits_mesh(ray: Ray, words: []f32, where: Mat4) -> Option<MeshHit>
```

A ray against a mesh the caller holds in hand: §8.10 vertices — fourteen words apiece, the first
three the corner — thrown through `where` and crossed triangle by triangle. `MeshHit` carries the
distance, the triangle index, the world point and the triangle's own face as the normal (turned
to point back at the ray). This is the CPU twin of what the GPU draws: the array a mesh was
uploaded from answers the pick through the same matrix the draw poses with, so the click and the
picture cannot drift. `nodes.pick_ray` walks a tree this way; a game with a single solid and no
node arena asks here. There is no acceleration structure — a hundred-thousand-triangle mesh is
a hundred thousand Möller–Trumbore tests per ray, and that is the whole contract.

### `resolve_aabb`

```dux
fn resolve_aabb(moving: AABB, still: AABB) -> Vec3
```

The smallest push that frees one box from another: the shallowest axis, away from the
centres — zero when they were never touching, which is how every standing-on-floor frame ends.

### `sweep_sphere`

```dux
fn sweep_sphere(origin: Vec3, velocity: Vec3, radius: f32, walls: []AABB) -> f32
```

How much of `velocity` a sphere gets before it touches a wall: the expanded-box cast,
`0.0` already inside, `1.0` for the whole free path, the earliest wall winning.

## The colour shelf

Colours are linear `f32`s with alpha; sRGB enters and leaves only through this shelf, and
the HDR frame's tone map has the last word on everything drawn with them.

### `Color`

Four `f32`s `r`, `g`, `b`, `a` in linear space — the colour of a shape record, a light, a clear.

### `black`

Zero light, full opacity — the void under most of the test cases' pixels.

### `white`

Full light, full opacity — the tone map's reference grey before exposure gets it.

### `colour`

```dux
fn colour(r: f32, g: f32, b: f32, a: f32) -> Color
```

The free constructor for the linear values already in hand; `Color.new` is the same door spelled longer.

### `from_srgb`

```dux
fn from_srgb(red: u8, green: u8, blue: u8, alpha: f32) -> Color
```

The bytes off a design tool, de-gammed to linear, alpha taken as-is because it is not encoded.

### `to_srgb`

The components back through the sRGB curve for a byte-shaped world; alpha rides through untouched.

### `to_linear`

The components back down the sRGB curve — its own inverse, applied twice, loses nothing a game notices.

### `with_alpha`

The same colour at a new opacity — the fade of an overlay, the damage flash, the blink.

### `scaled`

`Color.scaled(k)` dims or blows up every channel including alpha, the exposure's coarse knob.

### `from_srgb`/`to_srgb` round-trip

The pair is the documented promise: bytes down, bytes up, and the picture that comes back is
the picture that went in, channel for channel, within a byte.

## The gamma and helper shelf

### `srgb_to_linear`

One channel off the sRGB curve and into light, the kink handled below the breakpoint.

### `linear_to_srgb`

One channel back onto the sRGB curve, the inverse of `srgb_to_linear` to rounding.

### `level_axis`

```dux
fn level_axis(forward: Vec3) -> Vec3
```

The nearest honest up for a camera looking nearly straight up or down — the vector `look_at`
borrows so the basis never degenerates.

### `GOLD`

The cube's colour in every example and screenshot test: linear, saturated, unmistakable.

### `SILVER`

The grid's grey: bright enough to read under the tone map, quiet enough to sit under gold.

### `CRIMSON`

The warm alarm in the overlay's red line and the shadow case's second light.

### `FOREST`

The green of the second cube in the anchor, chosen to stay distinct through the tone map.

### `SKY`

The blue of clear-colour frames that need to read as sky in a PNG assertion.

## The culling shelf

### `Plane`

A unit `normal` and a `constant`: the half-space a frustum face carves out of the world.

### `side`

```dux
fn side(self, p: Vec3) -> f32
```

Signed distance from the plane: positive in front, negative behind, zero on the face itself.

### `Frustum`

The six planes of a view-projection, the question every record's AABB is asked against each frame.

### `from_view_proj`

```dux
fn from_view_proj(m: Mat4) -> Frustum
```

The six faces read off a view-projection matrix (the Gribb–Hartmann way, rows not columns,
each normalised) — the camera's pyramid in world clothes.

### `open_all`

The frustum that culls nothing: the debug switch, and how the cull test proves it can be bypassed.

### `has_point`

Is the point inside all six half-spaces — the tight test corners and lights get.

### `has_aabb`

Does the box survive the six planes: all-six-behind is out, one-plane-behind is also out,
and anything else gets drawn — the test every record in the arena passes or fails.

### `row_edge`

```dux
fn row_edge(m: Mat4, a: i64, b: i64, sign: f32) -> Plane
```

One frustum face as `row a ± row b` of the matrix, normalised — the arithmetic
`from_view_proj` folds its six planes through.

### `flipped`

The plane facing the other way, same face: how the half-space convention stays one sentence long.
