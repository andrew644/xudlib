#version 450core

precision highp float;
precision highp int;

#extension GL_GOOGLE_include_directive : require

#include "common.glsl"

// HDR in, display out (§8.13): the gathered bloom added on, exposure, the
// ACES approximation, a dither against banding, and the sRGB transfer.
// The one exit every frame takes once the main pass has written its
// floating-point world. The bloom arrives on binding 1; a frame that runs
// no bloom chain binds the scene there and leaves grade.z at zero.
layout(location = 0) in vec2 uv;

layout(location = 0) out vec4 out_colour;

layout(binding = 0) uniform mediump sampler2D hdr_scene;
layout(binding = 1) uniform mediump sampler2D bloom;

layout(push_constant) uniform Push {
    vec4 grade;        // x exposure, y dither amount, z bloom gain, w unused
} push;

vec3 xud_aces(vec3 colour) {
    colour = max(colour, vec3(0.0));
    vec3 rolled = (colour * (2.51 * colour + 0.03)) / (colour * (2.43 * colour + 0.59) + 0.14);
    return clamp(rolled, vec3(0.0), vec3(1.0));
}

// A cheap per-pixel hash, so the dither is a different lie on every pixel
// but the same lie every frame — nothing crawls.
float xud_hash(vec2 at) {
    vec3 wide = vec3(fract(at * vec2(123.34, 456.21)), fract(at.x * 333.3 + at.y * 777.7));
    wide = fract(wide * vec3(33.33, 21.11, 17.11));
    return fract((wide.x + wide.y) * wide.z);
}

void main() {
    vec3 scene = texture(hdr_scene, uv).rgb + texture(bloom, uv).rgb * push.grade.z;
    scene *= push.grade.x;
    scene = xud_aces(scene);
    float dither = (xud_hash(gl_FragCoord.xy) - 0.5) * push.grade.y;
    vec3 coded = vec3(
        xud_linear_to_srgb(clamp(scene.r + dither, 0.0, 1.0)),
        xud_linear_to_srgb(clamp(scene.g + dither, 0.0, 1.0)),
        xud_linear_to_srgb(clamp(scene.b + dither, 0.0, 1.0))
    );
    out_colour = vec4(coded, 1.0);
}
