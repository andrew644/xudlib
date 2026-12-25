#version 450core

precision highp float;
precision highp int;

// One step down the bloom chain (§8.12 pass 2, mips after the first). The
// same thirteen taps as the pre-pass, without the threshold — everything
// below the first mip is already lit-only, and re-thresholding would eat
// the light the previous step gathered.

layout(location = 0) in vec2 uv;

layout(location = 0) out vec4 out_colour;

layout(binding = 0) uniform mediump sampler2D source;

void main() {
    vec2 texel = 1.0 / vec2(textureSize(source, 0));
    vec3 folded = (
        texture(source, uv + vec2(-2.0,  2.0) * texel).rgb +
        texture(source, uv + vec2( 2.0,  2.0) * texel).rgb +
        texture(source, uv + vec2( 2.0, -2.0) * texel).rgb +
        texture(source, uv + vec2(-2.0, -2.0) * texel).rgb)
        + (
        texture(source, uv + vec2(-3.0,  0.0) * texel).rgb +
        texture(source, uv + vec2( 3.0,  0.0) * texel).rgb +
        texture(source, uv + vec2( 0.0,  3.0) * texel).rgb +
        texture(source, uv + vec2( 0.0, -3.0) * texel).rgb) * 1.26
        + (
        texture(source, uv + vec2(-1.0,  1.0) * texel).rgb +
        texture(source, uv + vec2( 1.0,  1.0) * texel).rgb +
        texture(source, uv + vec2( 1.0, -1.0) * texel).rgb +
        texture(source, uv + vec2(-1.0, -1.0) * texel).rgb) * 1.86
        + texture(source, uv).rgb * 2.27;
    out_colour = vec4(folded / 18.75, 1.0);
}
