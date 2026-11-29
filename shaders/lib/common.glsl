# ifndef XUD_COMMON_GLSL
# define XUD_COMMON_GLSL

// The same transfer curve xud/math's Color carries (design/06 §6.6). A
// fragment writes display-encoded values; the lighting maths happens linear.
float xud_srgb_to_linear(float channel) {
    float c = clamp(channel, 0.0, 1.0);
    if (c <= 0.04045) {
        return c / 12.92;
    }
    return pow((c + 0.055) / 1.055, 2.4);
}

float xud_linear_to_srgb(float channel) {
    float c = clamp(channel, 0.0, 1.0);
    if (c <= 0.0031308) {
        return c * 12.92;
    }
    return 1.055 * pow(c, 1.0 / 2.4) - 0.055;
}

vec4 xud_to_output(vec4 linear_colour) {
    return vec4(xud_linear_to_srgb(linear_colour.r),
                xud_linear_to_srgb(linear_colour.g),
                xud_linear_to_srgb(linear_colour.b),
                linear_colour.a);
}

# endif
