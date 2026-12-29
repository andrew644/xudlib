#version 450core

// The shadow sheet's instanced vertex stage: the same row of the instance
// table as vs/model_field, read through the same push block, and nothing
// else — the depth-only pass cares where the triangle lands, not what it is
// made of.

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

void main() {
    mat4 pose = fields.world[int(push.field_base) + gl_InstanceIndex];
    gl_Position = push.view_proj * pose * vec4(in_position, 1.0);
}
