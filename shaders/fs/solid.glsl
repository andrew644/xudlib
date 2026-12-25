#version 450core

precision highp float;

// One flat colour off the push. The user pass's own fragment stage.

layout(location = 0) out vec4 out_colour;

layout(push_constant) uniform Push {
    vec4 colour;
} push;

void main() {
    out_colour = push.colour;
}
