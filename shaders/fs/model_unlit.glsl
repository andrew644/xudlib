#version 450core

#extension GL_GOOGLE_include_directive : require

#include "common.glsl"

// The material with no lighting: a flat linear colour, encoded on the way to
// the display. The unlit pass is what a UI quad and a debug shape draw with.
layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 out_colour;

layout(push_constant) uniform Push {
    layout(offset = 64) vec4 base_colour;
} push;

void main() {
    out_colour = xud_to_output(push.base_colour);
}
