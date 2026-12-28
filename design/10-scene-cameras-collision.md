# xudlib design · §10 Scene, cameras, collision, picking

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§10**.

## 10. Scene, cameras, collision, picking

### 10.1 The transform hierarchy

```dux
struct Node {                      // a scene node: transform + the drawable it points at
    position: Vec3
    rotation: Quat
    scale: Vec3
    local: Mat4                    // recomputed when dirty
    world: Mat4                    // parent.world * local, computed by one walk
    parent: Option<*Node>
    first_child: Option<*Node>
    next_sibling: Option<*Node>
    mesh: Option<MeshHandle>
    material: Option<MatHandle>
    visible: bool
    world_dirty: bool
}
```

`g.draw_node(root)` walks, marks dirty ranges, computes world matrices once per frame per
subtree, and appends draw records. Nodes live in an arena that belongs to the `Scene`, not the
frame — a scene graph is long-lived, and §4.2's frame arena would delete it. `world_dirty` exists
so that a static level costs one walk at load and nothing after, and so a game that moves 200 of
10 000 nodes pays for 200 subtrees.

There is no component model. A node has a mesh, a material, a visibility bit, a `user` slot
(`rawptr`) and nothing else; games that want more hang their own record off the `user` slot. This
is the §1.1 non-goal ("no ECS") made concrete: the engine ships a tree and a draw list, because
that is what a renderer actually needs from a scene.

### 10.2 Cameras

`xud/camera` is a record of numbers plus four functions, and the engine's only knowledge that a
camera exists:

```dux
struct Camera {
    position: Vec3
    yaw: f32                         // radians, engine convention: -Z forward, +Y up
    pitch: f32
    fov_y: f32
    aspect: f32
    near: f32
    far: f32
    view: Mat4                       // cached, rebuilt when position/yaw/pitch change
    proj: Mat4                       // rebuilt when fov/aspect/near/far/extents change
    view_proj: Mat4
    frustum: Frustum                 // six planes, in world space, from view_proj
}
```

`camera.orbit(target, distance)`, `camera.third_person(target)`, `camera.first_person(origin)`,
`camera.top_down(area)`, `camera.ortho(width, height)` and `camera.from_matrix(m)` build one;
`cam.turn(dx, dy)`, `cam.move(dx, dy, dz, dt)`, `cam.zoom(delta)`, `cam.look_at(target)` and
`cam.update(input, dt)` drive it; `cam.pick_ray(px, py, viewport)` turns a mouse position into a
`Ray`. Pitch is clamped to ±89.9° so no game ships a flip. The projection bakes the Vulkan
depth range and the Y flip (§6), so a door-1 user never learns that NDC is upside down.

### 10.3 Culling and sorting (the part a game measures)

Per frame, in this order, all of it pure functions over arrays so §13.2 can pin it:

1. **Visibility walk**: skip a subtree when `!visible`; test its world AABB against the frustum; a
   miss skips the subtree, not just the node.
2. **Occlusion**: none in v1. A conservative portal/room system is the honest next step, and it
   needs the scene to describe rooms, which is a game's data, not the engine's.
3. **Bucketing**: opaque first with a depth pre-pass, then masked, then blended back-to-front by
   view-space depth of the AABB centre.
4. **Sorting inside a bucket**: pipeline key, then vertex buffer, then material set, then depth.
   The goal is one `vkCmdBindPipeline` per run and no descriptor-set-1 change inside a run.
5. **Instancing**: same `(mesh, material)` and a `!= 1` instance count → one indirect draw. The
   instance table is a storage buffer filled from the arena (`models_instanced_field.c` is the
   acceptance test).

The stats line reports `draws`, `batches`, `instances`, `instanced_saved` so a game can see the
difference between "2 000 objects" and "2 000 draws".

### 10.4 Collision and picking (the non-physics physics)

| Query | Door 1 | How |
|---|---|---|
| AABB ↔ AABB, sphere ↔ sphere, AABB ↔ sphere | `math.aabb_intersects_aabb(..)` etc. | pure functions, unit-tested |
| Ray ↔ AABB, ray ↔ sphere, ray ↔ triangle | `math.ray_hits_aabb(..) -> Option<f32>` | slab test, Möller–Trumbore |
| Ray ↔ scene | `nodes.pick_ray(root, ray) -> Option<Pick>` | AABB broad phase over the posed nodes, then triangle narrow phase on the hit pieces read through `model.words`; returns node, piece, triangle index, `t`, UV, world point. A solid with no node arena casts through `math.ray_hits_mesh(ray, words, where)` on the host's own copy of its vertices |
| Ray ↔ screen point | `g.pick_at(cam, root)`, `g.pick_ray(cam)`, `cam.pick_ray(px, py, w, h)` | the unprojection off the camera's inverted view-projection, then the above |
| Ground snap | `g.ground_y(x, z)` after `g.walk_on(field)` (`models_heightmap_rendering.c`) | bilinear on the game's own height grid (`xud/ground`) |
| Box overlap resolution | `math.resolve_aabb(motion, collider) -> Vec3` | smallest-axis push-out, the axis-aligned version of `models_box_collisions.c` |
| Swept sphere vs static AABBs | `math.sweep_sphere(origin, velocity, radius, colliders) -> f32` | per-axis clip; enough for a character controller, not a physics engine |

What is deliberately absent: rigid bodies, mass, joints, solvers, continuous collision, sleeping,
contacts, a scene query acceleration structure beyond a flat AABB array with a sort. A game that
needs those takes a physics library through cinterop; xudlib's job is to make the ray cast and the
AABB test fast, correct and free of allocation.

---

