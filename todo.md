# TODO

The road to 1.0 (§16's closing paragraph). Done since M9: the whole of the old todo list,
every `⚑` out of the design, the collision maths, the solid shelf, instanced draws, the collision ports, the transform hierarchy, the mesh authoring, and 19 of xudlibc's 24 examples ported — see
[`examples/README.md`](examples/README.md).

- The picking pair (§10.2/§10.4): `cam.pick_ray`, `g.pick_ray/pick_at`, and the world→screen
  projection; unlocks `core_world_screen`, `core_3d_picking`, `models_mesh_picking`.
- Heightmap mesh + `ground_y` (§10.4); unlocks `models_heightmap_rendering`.
- §14's budgets on one real GPU — the box `ADMIN.md` asks for; until then the gate prints
  llvmpipe numbers and says so.
