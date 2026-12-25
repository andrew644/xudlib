#version 450core

precision highp float;
precision highp int;

// One step up the bloom chain (§8.12 pass 3). The smaller mip is
// upsampled with a four-tap tent whose weights straddle the texel corner,
// and the same-size mip — the light this level gathered on the way down —
// is added on top. Two chains of images, never one image read and written
// in the same pass; that is the whole reason the up half has its own.

layout(location = 0) in vec2 uv;

layout(location = 0) out vec4 out_colour;

layout(binding = 0) uniform mediump sampler2D smaller;
layout(binding = 1) uniform mediump sampler2D same_size;

void main() {
    vec2 small_texel = 1.0 / vec2(textureSize(smaller, 0));
    vec3 lifted =
        texture(smaller, uv + vec2(-0.5, -0.5) * small_texel).rgb * 0.25 +
        texture(smaller, uv + vec2( 0.5, -0.5) * small_texel).rgb * 0.25 +
        texture(smaller, uv + vec2(-0.5,  0.5) * small_texel).rgb * 0.25 +
        texture(smaller, uv + vec2( 0.5,  0.5) * small_texel).rgb * 0.25;
    vec3 here = texture(same_size, uv).rgb;
    out_colour = vec4(lifted + here, 1.0);
}
