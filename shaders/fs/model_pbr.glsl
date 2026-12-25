#version 450core

precision highp float;
precision highp int;

#extension GL_GOOGLE_include_directive : require

#include "common.glsl"
#include "brdf.glsl"
#include "lighting.glsl"
#include "maps.glsl"
#include "shadow.glsl"

// The metallic-roughness fragment of §8.13: the sun (with its cascade
// shadow), the ambient sky, the frame's clustered point lights and its
// spots — writing linear HDR for the tonemap pass downstream. An unlit
// material (push.unlit > 0.5) answers with its base colour and nothing
// else, which is how the sky, the particles and a debug box draw in the
// same pass as everything lit.
layout(location = 0) in vec3 world;
layout(location = 1) in vec3 normal;
layout(location = 2) in vec2 uv;
layout(location = 3) in float view_depth;

layout(location = 0) out vec4 out_colour;

layout(push_constant) uniform Push {
    mat4 view_proj;
    vec4 base_colour;
    vec4 emissive;
    vec4 scalars;      // metallic, roughness, alpha mode, cutoff
    vec4 extras;       // bone slot, unused, map slot (-1 for none), unlit
} push;

layout(std430, binding = 2) readonly buffer ClusterGrid {
    uint grid[];       // per cluster: a count, then its point-light indices
} clusters;

void main() {
    vec4 cover = xud_paint(int(push.extras.z), uv);
    vec3 tinted = push.base_colour.rgb * cover.rgb;
    float opacity = push.base_colour.a * cover.a;
    float glow = push.emissive.w;
    float alpha_mode = push.scalars.z;
    if (alpha_mode > 0.5 && alpha_mode < 1.5 && opacity < push.scalars.w) {
        discard;
    }
    if (push.extras.w > 0.5) {
        out_colour = vec4(tinted + push.emissive.rgb * glow, opacity);
        return;
    }
    vec3 n = normalize(normal);
    vec3 v = normalize(frame.camera_row.xyz - world);
    vec3 albedo = tinted;
    float metal = push.scalars.x;
    float rough = max(push.scalars.y, 0.04);
    vec3 light = albedo * frame.ambient_row.rgb * frame.ambient_row.w;

    vec3 sun_dir = frame.sun_row.xyz;
    float ndl = dot(n, -sun_dir);
    if (ndl > 0.0) {
        float shade = xud_shadow(world, n, sun_dir, view_depth);
        light += xud_brdf_one(n, v, -sun_dir, albedo, metal, rough,
                              frame.sun_colour.rgb * frame.sun_colour.w * shade);
    }

    vec2 tile_uv = gl_FragCoord.xy / vec2(frame.splits.z, frame.splits.w);
    ivec3 cluster = xud_cluster_of(tile_uv, view_depth, frame.view_row.x, frame.view_row.y);
    int base = xud_cluster_index(cluster) * (1 + XUD_MAX_PER_CLUSTER);
    int held = int(clusters.grid[base]);
    for (int at = 0; at < held && at < XUD_MAX_PER_CLUSTER; at = at + 1) {
        int which = int(clusters.grid[base + 1 + at]);
        vec4 head = lights.rig[XUD_POINT_ROW(which)];
        vec4 body = lights.rig[XUD_POINT_ROW(which) + 1];
        vec3 to = head.xyz - world;
        float far = length(to);
        if (far > head.w) {
            continue;
        }
        light += xud_brdf_one(n, v, to / far, albedo, metal, rough,
                              body.rgb * body.w * xud_attenuate(far, head.w));
    }

    int spots = int(lights.rig[0].y);
    for (int at = 0; at < spots; at = at + 1) {
        vec4 head = lights.rig[XUD_SPOT_ROW(at)];
        vec4 aim = lights.rig[XUD_SPOT_ROW(at) + 1];
        vec4 cone = lights.rig[XUD_SPOT_ROW(at) + 2];
        vec4 body = lights.rig[XUD_SPOT_ROW(at) + 3];
        vec3 to = head.xyz - world;
        float far = length(to);
        if (far > head.w) {
            continue;
        }
        vec3 dir = to / far;
        float cos_edge = dot(dir, aim.xyz);
        if (cos_edge < cone.y) {
            continue;
        }
        float cone_shape = smoothstep(cone.y, cone.x, cos_edge);
        light += xud_brdf_one(n, v, dir, albedo, metal, rough,
                              body.rgb * body.w * xud_attenuate(far, head.w) * cone_shape);
    }

    light += push.emissive.rgb * glow;
    out_colour = vec4(light, opacity);
}
