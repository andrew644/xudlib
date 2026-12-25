#version 450core

precision highp float;
precision highp int;

// The bloom chain's door (§8.12 pass 2, first mip). HDR in, thresholded,
// 13 taps wide, half the size out. The threshold has a soft knee so a
// light at exactly the threshold doesn't switch on as a hard disc; the
// wide filter is the one the console bloom schools made standard — a
// cross of four at distance two, four axes at three, four diagonals at
// one, and the middle.

layout(location = 0) in vec2 uv;

layout(location = 0) out vec4 out_colour;

layout(binding = 0) uniform mediump sampler2D source;

const float THRESHOLD = 1.0;
const float KNEE = 0.6;

vec3 threshold(vec3 colour) {
    float br = max(colour.r, max(colour.g, colour.b));
    float soft = clamp(br - THRESHOLD + KNEE, 0.0, 2.0 * KNEE);
    soft = soft * soft / (4.0 * KNEE + 0.0001);
    float contribution = max(soft, br - THRESHOLD) / max(br, 0.0001);
    return colour * contribution;
}

void main() {
    vec2 texel = 1.0 / vec2(textureSize(source, 0));
    vec3 a = threshold(texture(source, uv + vec2(-2.0,  2.0) * texel).rgb);
    vec3 b = threshold(texture(source, uv + vec2( 2.0,  2.0) * texel).rgb);
    vec3 c = threshold(texture(source, uv + vec2( 2.0, -2.0) * texel).rgb);
    vec3 d = threshold(texture(source, uv + vec2(-2.0, -2.0) * texel).rgb);
    vec3 e = threshold(texture(source, uv + vec2(-3.0,  0.0) * texel).rgb);
    vec3 f = threshold(texture(source, uv + vec2( 3.0,  0.0) * texel).rgb);
    vec3 g = threshold(texture(source, uv + vec2( 0.0,  3.0) * texel).rgb);
    vec3 h = threshold(texture(source, uv + vec2( 0.0, -3.0) * texel).rgb);
    vec3 i = threshold(texture(source, uv + vec2(-1.0,  1.0) * texel).rgb);
    vec3 j = threshold(texture(source, uv + vec2( 1.0,  1.0) * texel).rgb);
    vec3 k = threshold(texture(source, uv + vec2( 1.0, -1.0) * texel).rgb);
    vec3 l = threshold(texture(source, uv + vec2(-1.0, -1.0) * texel).rgb);
    vec3 m = threshold(texture(source, uv).rgb);
    vec3 folded = (a + b + c + d)
        + (e + f + g + h) * 1.26
        + (i + j + k + l) * 1.86
        + m * 2.27;
    out_colour = vec4(folded / 18.75, 1.0);
}
