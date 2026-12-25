#version 450core

// Clip-space sprite: position and uv in, nothing else. The user pass's
// own vertex stage — a game that records its own pass usually brings its
// own shaders, and this is the test's.

layout(location = 0) in vec2 place;
layout(location = 1) in vec2 face;

layout(location = 0) out vec2 uv;

void main() {
    uv = face;
    gl_Position = vec4(place, 0.0, 1.0);
}
