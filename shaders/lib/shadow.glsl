# ifndef XUD_SHADOW_GLSL
# define XUD_SHADOW_GLSL

// 2-cascade CSM with PCF 3x3 (§8.13). A sun that asked for shadows uploaded
// a two-layer D32 map and set frame.sun_row.w to 1; every fragment picks its
// cascade by view depth and darkens by how many of nine taps say it is lit.

layout(binding = 3) uniform mediump sampler2DArray shadow_map;

float xud_cascade_shadow(mat4 light_clip, vec3 world, float ndl, float sheet) {
    vec4 clip = light_clip * vec4(world, 1.0);
    vec3 proj = clip.xyz / clip.w;
    vec2 uv = proj.xy * vec2(0.5, -0.5) + 0.5;
    if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0 || proj.z > 1.0) {
        return 1.0;
    }
    float bias = max(0.0015 * (1.0 - ndl), 0.0004);
    vec2 texel = vec2(1.0) / vec2(textureSize(shadow_map, 0).xy);
    float lit = 0.0;
    for (int y = -1; y <= 1; y = y + 1) {
        for (int x = -1; x <= 1; x = x + 1) {
            float depth = texture(shadow_map, vec3(uv + vec2(x, y) * texel, sheet)).r;
            lit += step(proj.z - bias, depth);
        }
    }
    return lit / 9.0;
}

float xud_shadow(vec3 world, vec3 n, vec3 sun_dir, float view_depth) {
    if (frame.sun_row.w < 0.5) {
        return 1.0;
    }
    float ndl = max(dot(n, -sun_dir), 0.0);
    if (view_depth <= frame.splits.x) {
        return xud_cascade_shadow(frame.cascade_zero, world, ndl, 0.0);
    }
    if (view_depth <= frame.splits.y) {
        return xud_cascade_shadow(frame.cascade_one, world, ndl, 1.0);
    }
    return 1.0;
}

# endif
