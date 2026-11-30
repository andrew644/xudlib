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
# one readback to a PNG the assertions and eyes both check.
#
# Ring 4 runs second because it costs no compile: it reads the source against
# docs/api/ rather than building anything (R4, design/13a §13.1).
#
# Ring 5 (the example set) arrives with the milestone that gives it something
# to check; until then a gate that skipped it would be lying, so it is absent
# rather than green.
set -euo pipefail

cd "$(dirname "$0")/.."

export DUX_STDLIB=${DUX_STDLIB:-$HOME/repos/duxlang}
PATH="$HOME/bin:$PATH"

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

step "the headless frame"
mkdir -p out
duxc run tests/render/case_triangle.dux

echo
echo "gate: green"
