#version 450core

precision highp float;
precision highp int;

// FXAA, the small preset, on the way out (§8.12). It runs after the
// tonemap because it wants display-encoded values — the luma it follows
// is the one the eye sees. A flat neighbourhood keeps its pixel; on an
// edge the pixel gets a three-tap blend straight across the steepest
// slope, so a one-texel step becomes a two-texel ramp and nothing else
// moves.

layout(location = 0) in vec2 uv;

layout(location = 0) out vec4 out_colour;

layout(binding = 0) uniform mediump sampler2D source;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);

void main() {
    vec2 texel = 1.0 / vec2(textureSize(source, 0));
    vec3 rgb_m = textureLod(source, uv, 0.0).rgb;
    vec3 rgb_n = textureLod(source, uv + vec2(0.0, -1.0) * texel, 0.0).rgb;
    vec3 rgb_s = textureLod(source, uv + vec2(0.0, 1.0) * texel, 0.0).rgb;
    vec3 rgb_e = textureLod(source, uv + vec2(1.0, 0.0) * texel, 0.0).rgb;
    vec3 rgb_w = textureLod(source, uv + vec2(-1.0, 0.0) * texel, 0.0).rgb;

    float luma_m = dot(rgb_m, LUMA);
    float luma_n = dot(rgb_n, LUMA);
    float luma_s = dot(rgb_s, LUMA);
    float luma_e = dot(rgb_e, LUMA);
    float luma_w = dot(rgb_w, LUMA);

    float low = min(luma_m, min(min(luma_n, luma_s), min(luma_e, luma_w)));
    float high = max(luma_m, max(max(luma_n, luma_s), max(luma_e, luma_w)));
    if (high - low < max(0.02, high * 0.125)) {
        out_colour = vec4(rgb_m, 1.0);
        return;
    }

    float across = abs(luma_w - luma_e);
    float along = abs(luma_n - luma_s);
    if (across >= along) {
        out_colour = vec4(rgb_w * 0.25 + rgb_m * 0.5 + rgb_e * 0.25, 1.0);
    } else {
        out_colour = vec4(rgb_n * 0.25 + rgb_m * 0.5 + rgb_s * 0.25, 1.0);
    }
}
