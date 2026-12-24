#version 450core

// The overlay's fragment, headed for the HDR target: the flat colour stays
// linear — the tonemap downstream is the one thing that encodes. Letters,
// HUD quads and any bare shape drawn into the main pass come through here.
layout(location = 0) in vec2 uv;
layout(location = 0) out vec4 out_colour;

layout(push_constant) uniform Push {
    layout(offset = 64) vec4 base_colour;
} push;

void main() {
    out_colour = push.base_colour;
}
