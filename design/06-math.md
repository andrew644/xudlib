# xudlib design · §6 Math

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§6**.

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

