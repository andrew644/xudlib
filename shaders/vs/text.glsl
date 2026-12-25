#version 450core

// The text pass's vertex stage: a glyph quad's corner in pixel space
// (origin top-left, §11), its spot in the atlas, and the run's colour
// riding per-vertex so one batch can hold every colour a frame drew.

layout(location = 0) in vec2 pen;
layout(location = 1) in vec2 face;
layout(location = 2) in vec4 tone;

layout(location = 0) out vec2 uv;
layout(location = 1) out vec4 tint;

layout(push_constant) uniform Push {
    mat4 pixels;
} push;

void main() {
    uv = face;
    tint = tone;
    gl_Position = push.pixels * vec4(pen, 0.0, 1.0);
}
