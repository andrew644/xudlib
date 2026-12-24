# ifndef XUD_BRDF_GLSL
# define XUD_BRDF_GLSL

// The metallic-roughness BRDF of §8.13: GGX normals, Smith visibility,
// Schlick Fresnel — the split-sum every glTF viewer agrees on. All three
// take the roughness already clamped away from zero; fs/model_pbr clamps.

float xud_distribution_ggx(float n_dot_h, float a, float a_sq) {
    float n_h_sq = n_dot_h * n_dot_h;
    float d = n_h_sq * (a_sq - 1.0) + 1.0;
    return a_sq / (3.14159265 * d * d + 1e-7);
}

float xud_geometry_smith(float n_dot_v, float n_dot_l, float a) {
    float a_sq = a * a;
    float gv = n_dot_v + sqrt(a_sq + (1.0 - a_sq) * n_dot_v * n_dot_v);
    float gl = n_dot_l + sqrt(a_sq + (1.0 - a_sq) * n_dot_l * n_dot_l);
    return 0.5 / max(gv * gl, 1e-7);
}

vec3 xud_fresnel_schlick(vec3 f0, float u) {
    float m = pow(clamp(1.0 - u, 0.0, 1.0), 5.0);
    return f0 + (vec3(1.0) - f0) * m;
}

// One light, one surface patch, no attenuation folded in: the radiance the
// fragment owes that light, scaled by whatever falloff the caller measured.
vec3 xud_brdf_one(vec3 n, vec3 v, vec3 l, vec3 albedo, float metal, float rough, vec3 radiance) {
    vec3 h = normalize(v + l);
    float n_dot_v = max(dot(n, v), 1e-4);
    float n_dot_l = max(dot(n, l), 0.0);
    float n_dot_h = max(dot(n, h), 0.0);
    float h_dot_v = max(dot(h, v), 0.0);
    float a = rough * rough;
    vec3 f0 = mix(vec3(0.04), albedo, metal);
    vec3 fresnel = xud_fresnel_schlick(f0, h_dot_v);
    vec3 diffuse = albedo * (1.0 - metal) / 3.14159265;
    vec3 specular = fresnel * xud_distribution_ggx(n_dot_h, a, a * a) * xud_geometry_smith(n_dot_v, n_dot_l, a);
    return (diffuse + specular) * radiance * n_dot_l;
}

# endif
