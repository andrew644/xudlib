#version 450core

// The skinned vertex stage (the pbr pipeline's skinning variant, §8.10).
// The vertices wait in the author's bind space; the skinning equation of
// glTF 2.0 bends them before the camera's matrix lands:
//
//   skin.matrix = Σ weight[i] · bone[base + joint[i]]
//
// The bone matrices ride the scene's bone buffer — one buffer for every
// skeleton on the frame — and the draw's tail word names the skeleton's
// first bone slot, in matrices. Position and normal bend together, so a
// turning shoulder lights like a turning shoulder.
//
// This is its own source rather than a specialization flag on model_lit
// because the validation layers count a descriptor and an attribute as
// "used" even behind a false constant, and the shadow pass shares model_lit
// with nothing bound at all.

layout(location = 0) in vec3 in_position;
layout(location = 1) in vec3 in_normal;
layout(location = 2) in vec2 in_uv;
layout(location = 3) in uvec4 in_joints;
layout(location = 4) in vec4 in_weights;

layout(push_constant) uniform Push {
    mat4 view_proj;
    vec4 base_colour;
    vec4 emissive;
    vec4 scalars;
    vec4 tail;         // x: the draw's first bone slot
} push;

layout(std430, binding = 6) readonly buffer Bones {
    mat4 bone[];
} skeleton;

layout(location = 0) out vec3 world;
layout(location = 1) out vec3 normal;
layout(location = 2) out vec2 uv;
layout(location = 3) out float view_depth;

void main() {
    int base = int(push.tail.x);
    vec4 bent = vec4(0.0);
    vec4 face = vec4(0.0);
    for (int at = 0; at < 4; at = at + 1) {
        float lean = in_weights[at];
        if (lean <= 0.0) {
            continue;
        }
        mat4 bind = skeleton.bone[base + int(in_joints[at])];
        bent += lean * (bind * vec4(in_position, 1.0));
        face += lean * (bind * vec4(in_normal, 0.0));
    }
    vec3 place = bent.xyz;
    world = place;
    normal = face.xyz;
    uv = in_uv;
    vec4 clip = push.view_proj * vec4(place, 1.0);
    view_depth = clip.w;
    gl_Position = clip;
}
