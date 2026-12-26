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

step "the asset fixtures"
duxc run tools/mint.dux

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

step "the light cull"
duxc run tests/render/case_light_cull.dux

step "the headless wheel"
duxc run tests/render/case_wheel.dux

step "the windowed resize"
duxc run tests/render/case_resize.dux

step "the anchor runs"
duxc build examples/anchor.dux -o out/anchor 2>/dev/null || duxc build examples/anchor.dux
XUD_HIDDEN=1 XUD_FRAMES=40 out/anchor > out/anchor.log 2>&1 || { cat out/anchor.log; exit 1; }
grep -q "leaked" out/anchor.log && { echo "anchor leaked"; cat out/anchor.log; exit 1; }
grep -q "inside an active render pass" out/anchor.log && { echo "anchor drew inside the pass"; exit 1; }

step "the window example builds"
duxc build examples/hello_window.dux -o out/hello_window
duxc build examples/models_lighting.dux -o out/models_lighting
duxc build examples/hello_model.dux -o out/hello_model
duxc build examples/hello_textured_model.dux -o out/hello_textured_model
duxc build examples/hello_animated_model.dux -o out/hello_animated_model
duxc build examples/own_pass.dux -o out/own_pass

step "the lighting example runs"
XUD_HIDDEN=1 XUD_FRAMES=8 ./out/models_lighting

step "the model examples run"
for made in hello_model hello_textured_model hello_animated_model; do
    XUD_HIDDEN=1 XUD_FRAMES=8 ./out/$made > out/$made.log 2>&1 || { cat out/$made.log; exit 1; }
    grep -q "leaked" out/$made.log && { echo "$made leaked"; cat out/$made.log; exit 1; }
    grep -qi "validation" out/$made.log && { echo "$made drew complaints"; cat out/$made.log; exit 1; }
done
duxc build examples/showcase.dux -o out/showcase

step "the showcase runs"
XUD_HIDDEN=1 XUD_FRAMES=8 ./out/showcase

step "the escape hatch example runs"
XUD_HIDDEN=1 XUD_FRAMES=8 ./out/own_pass > out/own_pass.log 2>&1 || { cat out/own_pass.log; exit 1; }
grep -q "leaked" out/own_pass.log && { echo "own_pass leaked"; cat out/own_pass.log; exit 1; }

echo
echo "gate: green"
