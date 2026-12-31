#!/usr/bin/env bash
# The gate (design/13.1), as far as the repository has one today.
#
#   duxc test            ring 1: pure CPU, no device
#   tools/doccheck       ring 4: every published declaration is written down
#   shaders/build.sh     ring 2: GLSL to SPIR-V, and the Dux table
#   shaders/validate.sh  ring 2: spirv-val on every module
#   tools/layout_gate.sh ring 1: xud/math's bytes against the same C structs
#
# Ring 3: the headless frame — one device, one offscreen target, one draw,
# one readback to a PNG the assertions and eyes both check; the wheel —
# the same frame loop the window runs, spun headless for seven rounds; and
# the windowed resize, which skips itself politely when the box has no display.
#
# Ring 4 runs second because it costs no compile: it reads the source against
# docs/api/ rather than building anything (R4, design/13a §13.1).
#
# Ring 5: the example set. hello_window is built (presenting needs a display
# this gate does not have, so running it stays a human act: XUD_FRAMES=N
# spins it for a while and exits).
set -euo pipefail

cd "$(dirname "$0")/.."

PATH="$HOME/bin:$PATH"

# Ring 1 writes its fixtures and its pictures here, so the directory is
# there before the first test runs, not before the first render. The assets
# directory belongs to mint, and fopen does not make directories for it.
mkdir -p out
mkdir -p out/assets

step() {
    echo
    echo "── $*"
}

step "duxc test"
duxc test

step "tools/doccheck --self-test"
tools/doccheck --self-test

step "tools/doccheck"
tools/doccheck

step "shaders/build.sh"
shaders/build.sh

step "shaders/validate.sh"
shaders/validate.sh

step "the table is the one the shaders build"
# A committed generated file is only honest if rebuilding it changes nothing.
shaders/build.sh >/dev/null
if ! git diff --exit-code --quiet src/vk/spirv_table.dux; then
    echo "src/vk/spirv_table.dux is stale: commit the rebuild shaders/build.sh just did" >&2
    git --no-pager diff --stat src/vk/spirv_table.dux >&2
    exit 1
fi

step "tools/layout_gate.sh"
tools/layout_gate.sh

step "the frustum cull"
duxc run tests/scene/case_cull.dux

step "the headless frame"
duxc run tests/render/case_triangle.dux

step "the shape kit"
duxc run tests/render/case_shapes.dux

step "the shadow case"
duxc run tests/render/case_shadow.dux

step "the troupe case"
duxc run tests/render/case_troupe.dux

step "the asset fixtures"
duxc run tools/mint.dux

step "the fixture face"
duxc run tools/mint_font.dux

step "the model case"
duxc run tests/render/case_model.dux

step "the skin case"
duxc run tests/render/case_skin.dux

step "the post chain"
duxc run tests/render/case_post.dux

step "the escape hatch"
duxc run tests/render/case_rendertarget.dux

step "the letters arrive"
duxc run tests/render/case_text.dux

step "the sound renders silence on time (the audio case)"
duxc run tests/audio/case_audio.dux

step "the pipeline cache blob"
duxc run tests/render/case_pipeline_cache.dux

step "the leak gate"
duxc run tests/leak_gate.dux > out/leak_gate.log 2>&1 || { cat out/leak_gate.log; exit 1; }
grep -q "leaked" out/leak_gate.log && { echo "the leak gate leaked"; cat out/leak_gate.log; exit 1; }
grep -qi "validation" out/leak_gate.log && { echo "the leak gate drew complaints"; cat out/leak_gate.log; exit 1; }

step "the budgets, measured"
duxc run tests/render/case_budgets.dux
duxc build tests/render/case_budgets.dux -o out/case_budgets_release --release
XUD_RELEASE=1 out/case_budgets_release
duxc build examples/anchor.dux -o out/anchor_release --release
size=$(stat -c%s out/anchor_release)
if [ "$size" -le 1572864 ]; then verdict=ok; else verdict=over; fi
echo "budget binary_bytes=$size limit=1572864 verdict=$verdict"
grep -q "unloaded=all" out/leak_gate.log || { echo "the leak gate did not unload"; cat out/leak_gate.log; exit 1; }

step "the light cull"
duxc run tests/render/case_light_cull.dux

step "xud-inspect reads each kind of file"
duxc build tools/inspect.dux -o out/xud-inspect
out/xud-inspect out/assets/tank.gltf | grep -q "nodes      =2" || { echo "xud-inspect misread the tank"; exit 1; }
out/xud-inspect out/triangle.png | grep -q "width      =64" || { echo "xud-inspect misread the triangle"; exit 1; }
out/xud-inspect out/hum.wav | grep -q "frames     =4800" || { echo "xud-inspect misread the hum"; exit 1; }
out/xud-inspect out/case_pipeline_cache.bin | grep -q "header version 1" || { echo "xud-inspect misread the cache"; exit 1; }

step "the headless wheel"
duxc run tests/render/case_wheel.dux

step "the windowed resize"
duxc run tests/render/case_resize.dux

step "the anchor runs"
duxc build examples/anchor.dux -o out/anchor 2>/dev/null || duxc build examples/anchor.dux
XUD_HIDDEN=1 XUD_FRAMES=40 XUD_SHOT=out/anchor.png out/anchor > out/anchor.log 2>&1 || { cat out/anchor.log; exit 1; }
grep -q "leaked" out/anchor.log && { echo "anchor leaked"; cat out/anchor.log; exit 1; }
grep -q "inside an active render pass" out/anchor.log && { echo "anchor drew inside the pass"; exit 1; }
grep -q "screenshot=true" out/anchor.log || { echo "anchor saved no screenshot"; exit 1; }

step "the window example builds"
duxc build examples/hello_window.dux -o out/hello_window
duxc build examples/models_lighting.dux -o out/models_lighting
duxc build examples/hello_model.dux -o out/hello_model
duxc build examples/models_instanced_field.dux -o out/models_instanced_field
duxc build examples/models_box_collisions.dux -o out/models_box_collisions
duxc build examples/breakout_3d.dux -o out/breakout_3d
duxc build examples/models_yaw_pitch_roll.dux -o out/models_yaw_pitch_roll
duxc build examples/models_mesh_generation.dux -o out/models_mesh_generation
duxc build examples/core_world_screen.dux -o out/core_world_screen
duxc build examples/core_3d_picking.dux -o out/core_3d_picking
duxc build examples/models_heightmap_rendering.dux -o out/models_heightmap_rendering
duxc build examples/models_mesh_picking.dux -o out/models_mesh_picking
duxc build examples/hello_textured_model.dux -o out/hello_textured_model
duxc build examples/hello_animated_model.dux -o out/hello_animated_model
duxc build examples/own_pass.dux -o out/own_pass
duxc build examples/models_waving_cubes.dux -o out/models_waving_cubes
duxc build examples/camera_free.dux -o out/camera_free
duxc build examples/camera_first_person.dux -o out/camera_first_person
duxc build examples/hello_font.dux -o out/hello_font
duxc build examples/hello_audio.dux -o out/hello_audio
duxc build examples/hello_audio_stream.dux -o out/hello_audio_stream
duxc build examples/audio_sound_positioning.dux -o out/audio_sound_positioning
duxc build examples/models_geometric_shapes.dux -o out/models_geometric_shapes

step "the lighting example runs"
XUD_HIDDEN=1 XUD_FRAMES=8 XUD_SHOT=out/models_lighting.png ./out/models_lighting
grep -q "screenshot=true" <<< "$(XUD_HIDDEN=1 out/models_lighting --headless 2>&1)" || { echo "models_lighting saved no screenshot headless"; exit 1; }

step "the model examples run"
for made in hello_model hello_textured_model hello_animated_model models_instanced_field; do
    XUD_HIDDEN=1 XUD_FRAMES=8 XUD_SHOT=out/$made.png ./out/$made > out/$made.log 2>&1 || { cat out/$made.log; exit 1; }
    grep -q "leaked" out/$made.log && { echo "$made leaked"; cat out/$made.log; exit 1; }
    grep -qi "validation" out/$made.log && { echo "$made drew complaints"; cat out/$made.log; exit 1; }
    grep -q "screenshot=true" out/$made.log || { echo "$made saved no screenshot"; cat out/$made.log; exit 1; }
done
duxc build examples/showcase.dux -o out/showcase

step "the showcase runs"
XUD_HIDDEN=1 XUD_FRAMES=8 XUD_SHOT=out/showcase.png ./out/showcase

step "the escape hatch example runs"
XUD_HIDDEN=1 XUD_FRAMES=8 XUD_SHOT=out/own_pass.png ./out/own_pass > out/own_pass.log 2>&1 || { cat out/own_pass.log; exit 1; }
grep -q "leaked" out/own_pass.log && { echo "own_pass leaked"; cat out/own_pass.log; exit 1; }
grep -q "screenshot=true" out/own_pass.log || { echo "own_pass saved no screenshot"; exit 1; }

step "the camera, font, and audio examples run"
for made in models_waving_cubes camera_free camera_first_person hello_font hello_audio hello_audio_stream audio_sound_positioning models_geometric_shapes models_box_collisions breakout_3d models_yaw_pitch_roll models_mesh_generation core_world_screen core_3d_picking models_heightmap_rendering models_mesh_picking; do
    XUD_HIDDEN=1 XUD_FRAMES=8 XUD_AUDIO=null XUD_SHOT=out/$made.png ./out/$made > out/$made.log 2>&1 || { cat out/$made.log; exit 1; }
    grep -q "leaked" out/$made.log && { echo "$made leaked"; cat out/$made.log; exit 1; }
    grep -q "screenshot=true" out/$made.log || { echo "$made saved no screenshot"; exit 1; }
done

step "every example answers --headless"
duxc build examples/hello_window.dux -o out/hello_window 2>/dev/null || true
for made in hello_window hello_model hello_textured_model hello_animated_model models_lighting showcase own_pass anchor models_waving_cubes models_instanced_field models_box_collisions breakout_3d camera_free camera_first_person hello_font hello_audio hello_audio_stream audio_sound_positioning models_geometric_shapes models_yaw_pitch_roll models_mesh_generation; do
    XUD_SHOT=out/headless_$made.png XUD_AUDIO=null out/$made --headless > out/headless_$made.log 2>&1 || { echo "$made --headless failed"; cat out/headless_$made.log; exit 1; }
    grep -q "leaked" out/headless_$made.log && { echo "$made --headless leaked"; cat out/headless_$made.log; exit 1; }
    grep -q "screenshot=true" out/headless_$made.log || { echo "$made --headless saved no screenshot"; cat out/headless_$made.log; exit 1; }
done

echo
echo "gate: green"
