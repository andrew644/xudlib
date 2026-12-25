#version 450core

precision highp float;

// The text pass's fragment stage: the atlas holds coverage in its one
// channel; the run's colour shows through it.

layout(location = 0) in vec2 uv;
layout(location = 1) in vec4 tint;

layout(location = 0) out vec4 out_colour;

layout(binding = 0) uniform mediump sampler2D atlas;

void main() {
    float cover = texture(atlas, uv).r;
    out_colour = vec4(tint.rgb, tint.a * cover);
}
