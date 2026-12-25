#version 450core

precision highp float;

// One texture, straight through. The half of the escape-hatch lesson
// that proves an offscreen target came back as an ordinary picture.

layout(location = 0) in vec2 uv;

layout(location = 0) out vec4 out_colour;

layout(binding = 0) uniform mediump sampler2D picture;

void main() {
    out_colour = texture(picture, uv);
}
