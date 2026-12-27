# TODO

The road to 1.0 (§16's closing paragraph). Done since M9: the whole of the old todo list,
every `⚑` out of the design, and 13 of xudlibc's 24 examples ported — see
[`examples/README.md`](examples/README.md).

- Instanced draws (§10.3): one indirect draw per `(mesh, material)` run; unlocks
  `models_instanced_field` and turns §14's draw-call line from `over` to measured.
- The transform hierarchy (§10.1): `Node`, posed draws, and procedural mesh authoring through
  door 1; unlocks `models_yaw_pitch_roll` and `models_mesh_generation`.
- The picking pair (§10.2/§10.4): `cam.pick_ray`, `g.pick_ray/pick_at`, and the world→screen
  projection; unlocks `core_world_screen`, `core_3d_picking`, `models_mesh_picking`.
- The collision maths (§10.4): `math.resolve_aabb` and `math.sweep_sphere` with ring-1 tests;
  unlocks `models_box_collisions` and `breakout_3d`.
- The primitive shelf in `xud/shapes` (§6): sphere, cylinder, capsule, arena-backed; unlocks
  `models_geometric_shapes`.
- Heightmap mesh + `ground_y` (§10.4); unlocks `models_heightmap_rendering`.
- §14's budgets on one real GPU — the box `ADMIN.md` asks for; until then the gate prints
  llvmpipe numbers and says so.
- §8.15's object names and debug markers (`vkSetDebugUtilsObjectNameEXT`, pass labels).
