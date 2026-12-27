# The example set — the door-1 checklist (§9.4, §13.5)

xudlibc ships 24 examples; xudlib answers each one with a port or a decision. Every port is
built by the gate (`tools/test.sh`), answers `--headless` with a stamped PNG (§13.3), and runs
under the leak checks. The design doc's 1.0 bar (§16) is: every one of the 24 ported, or
explicitly dropped with its reason written here.

## Ported (13)

| xudlibc | xudlib | What proves it |
|---|---|---|
| `hello_triangle.c` | `anchor.dux` | §1's sample verbatim; `case_triangle` asserts the pixels |
| `hello_context.c` | `hello_window.dux` | the headless wheel (`case_wheel`) and the live window |
| `hello_model.c` | `hello_model.dux` | `case_model` |
| `hello_textured_model.c` | `hello_textured_model.dux` | `case_model`'s textured document |
| `hello_font.c` | `hello_font.dux` | `case_text` (bake, kerning, atlas, overlay) |
| `hello_audio.c` | `hello_audio.dux` | `case_audio` |
| `hello_audio_stream.c` | `hello_audio_stream.dux` | `case_audio`'s streamed sound |
| `audio_sound_positioning.c` | `audio_sound_positioning.dux` | `case_audio`'s `1/(1+d²)` fade |
| `camera_free.c` | `camera_free.dux` | `case_cull` and the camera's frustum tests |
| `camera_first_person.c` | `camera_first_person.dux` | same |
| `models_lighting.c` | `models_lighting.dux` | `case_shadow`, `case_light_cull` |
| `models_waving_cubes.c` | `models_waving_cubes.dux` | the arena's per-frame rebuild under the budget case |
| `core_rendertarget.c` | `own_pass.dux` (+ `case_rendertarget`) | §8.12's escape hatch, reviewed against the design |

Beyond the 24: `models_lighting`'s sibling `hello_animated_model.dux` (skinning, M7) and
`showcase.dux` (the whole rig at once).

## Dropped with a reason (1)

| xudlibc | Why |
|---|---|
| `hello_ui.c` | §1.1 puts an immediate-mode UI toolkit out of v1 ("no 2D engine", and ImGui is C++ which §9.1's interop rules exclude). The stat overlay and `xud/text` are the HUD surface a 3D engine owes; a widget library is a project in disguise. |

## Waiting on their feature (10)

Each of these is blocked on one named §10 feature, and the feature is the milestone, not the
example:

| xudlibc | Waiting on |
|---|---|
| `core_world_screen.c` | `cam.project`/`pick_ray` — the screen↔world pair (§10.2) |
| `core_3d_picking.c` | `g.pick_ray` / `g.pick_at` — AABB broad phase + triangle narrow phase (§10.4) |
| `models_mesh_picking.c` | the same, against loaded meshes (§10.4) |
| `models_box_collisions.c` | `math.resolve_aabb` — smallest-axis push-out (§10.4) |
| `breakout_3d.c` | `math.resolve_aabb` + swept sphere, then a paddle and a ball (§10.4) |
| `models_geometric_shapes.c` | the primitive shelf in `xud/shapes` — sphere, cylinder, capsule (§6's shapes, arena-backed) |
| `models_yaw_pitch_roll.c` | posed draws — a `Quat` on `shapes.cube` (the transform hierarchy, §10.1) |
| `models_mesh_generation.c` | procedural meshes through door 1 — authoring vertices into the arena (§10.1) |
| `models_heightmap_rendering.c` | a heightmap mesh and `ground_y` bilinear lookup (§10.4) |
| `models_instanced_field.c` | instanced draws — one indirect draw per `(mesh, material)` (§10.3; this is also the draw-call budget line in §14) |
