#version 450core

// The lit mesh's vertex stage: a world-space position, a world-space normal
// and a uv, through the camera's matrix. The kit bakes its vertices into the
// world, so no model matrix rides along; M6's loaded models will.
layout(location = 0) in vec3 in_position;
layout(location = 1) in vec3 in_normal;
layout(location = 2) in vec2 in_uv;

layout(push_constant) uniform Push {
    mat4 view_proj;
} push;

layout(location = 0) out vec3 world;
layout(location = 1) out vec3 normal;
layout(location = 2) out vec2 uv;
layout(location = 3) out float view_depth;

void main() {
    world = in_position;
    normal = in_normal;
    uv = in_uv;
    vec4 clip = push.view_proj * vec4(in_position, 1.0);
    view_depth = clip.w;
    gl_Position = clip;
}
