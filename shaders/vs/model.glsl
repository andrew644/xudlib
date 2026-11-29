#version 450core

// Door 2's vertex stage for a static mesh: position and a uv, through the
// camera's matrix. One entry point, no specialization constants yet; skinning
// and morphs arrive as their own sources (design/08d).
layout(location = 0) in vec3 in_position;
layout(location = 1) in vec2 in_uv;

layout(push_constant) uniform Push {
    mat4 view_proj;
} push;

layout(location = 0) out vec2 uv;

void main() {
    uv = in_uv;
    gl_Position = push.view_proj * vec4(in_position, 1.0);
}
