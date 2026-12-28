# Examples, and what each one proves

These are ports of the xudlibc example set — the same subjects, rendered through the public
doors — plus a handful of our own. Every one builds and runs headless under Vulkan validation
under the leak checks. The design doc's 1.0 bar (§16) is: every one of the 24 ported, or
dropped with a reason written down.

## Ported (22)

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
| `models_geometric_shapes.c` | `models_geometric_shapes.dux` | the solid shelf: `case_shapes` bakes and culls all six |
| `models_instanced_field.c` | `models_instanced_field.dux` | 169 poses, two draws: `instances=2704 saved=2688` on the last line (§10.3) |
| `models_box_collisions.c` | `models_box_collisions.dux` | the crate yard: `math.resolve_aabb` slides the player along crates (§10.4) |
| `breakout_3d.c` | `breakout_3d.dux` | the ball's frame is one `math.sweep_sphere`; bricks knock out on the hit face (§10.4) |
| `models_yaw_pitch_roll.c` | `models_yaw_pitch_roll.dux` | the gyroscope: nested nodes each spinning one axis, a ring of tanks, one instanced draw (§10.1) |
| `models_mesh_generation.c` | `models_mesh_generation.dux` | `model.author` files fourteen words a vertex; wave, cone and slab ring wear the nodes (§10.1) |
| `core_world_screen.c` | `core_world_screen.dux` | `g.project` answers pixels, `cam.pick_ray` answers a world ray, and the round trip points back at what it saw (§10.2) |
| `core_3d_picking.c` | `core_3d_picking.dux` | `nodes.pick_ray`: AABB broad phase, triangle narrow phase, nearest wins with uv and world point (§10.4) |
| `models_heightmap_rendering.c` | `models_heightmap_rendering.dux` | `ground.words` authors 2 304 cells into one mesh; a ring of tanks stands on `g.ground_y`, not in it (§10.4) |

## Dropped with a reason (1)

| xudlibc | Why |
|---|---|
| `hello_ui.c` | §1.1 puts an immediate-mode UI toolkit out of v1 ("no 2D engine", and ImGui is C++ which §9.1's interop rules exclude). The stat overlay and `xud/text` are the HUD surface a 3D engine owes; a widget library is a project in disguise. |

## Waiting on their feature (1)

Each of these is blocked on one named §10 feature, and the feature is the milestone, not the
example:

| xudlibc | Waiting on |
|---|---|
| `models_mesh_picking.c` | a mesh-library pick without a node arena — the picking core is ported (`core_3d_picking`), this one wants the original's part-indexed mesh API |
