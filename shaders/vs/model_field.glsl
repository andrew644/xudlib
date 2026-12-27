#version 450core

// The instanced mesh's vertex stage: the same world-space triangle as
// vs/model_lit, laid once per row of the instance table. The kit culled and
// compacted those rows before the draw; push names the run's first row and
// gl_InstanceIndex walks the rest.

layout(location = 0) in vec3 in_position;
layout(location = 1) in vec3 in_normal;
layout(location = 2) in vec2 in_uv;

layout(push_constant) uniform Push {
    mat4 view_proj;
    vec4 look_low;
    vec4 look_mid;
    vec4 look_high;
    float bone_base;
    float field_base;
} push;

layout(std430, binding = 7) readonly buffer Fields {
    mat4 world[];
} fields;

layout(location = 0) out vec3 world;
layout(location = 1) out vec3 normal;
layout(location = 2) out vec2 uv;
layout(location = 3) out float view_depth;

void main() {
    mat4 pose = fields.world[int(push.field_base) + gl_InstanceIndex];
    vec3 placed = (pose * vec4(in_position, 1.0)).xyz;
    mat3 turn = mat3(pose);
    world = placed;
    normal = turn * in_normal;
    uv = in_uv;
    vec4 clip = push.view_proj * vec4(placed, 1.0);
    view_depth = clip.w;
    gl_Position = clip;
}
