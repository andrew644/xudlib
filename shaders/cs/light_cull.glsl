#version 450core

#extension GL_GOOGLE_include_directive : require

#include "lighting.glsl"

// One workgroup per cluster column-strip: every cluster empties its light
// list and refills it with the points whose reach touches its world box.
// The engine uploaded the boxes once; the lists live for one frame.
// The Frame uniform and the Lights rig ride the same buffers the main
// pass binds; the grid comes out the other end for the fragment shader.

layout(std430, binding = 2) writeonly buffer ClusterGrid {
    uint grid[];
} clusters;

layout(std430, binding = 4) readonly buffer ClusterBounds {
    vec4 bounds[];     // per cluster: min.xyz then max.xyz
} boxen;

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

void main() {
    int tx = int(gl_GlobalInvocationID.x);
    int ty = int(gl_GlobalInvocationID.y);
    int slice = int(gl_GlobalInvocationID.z);
    if (tx >= XUD_TILE_X || ty >= XUD_TILE_Y || slice >= XUD_SLICES) {
        return;
    }
    int cluster = (slice * XUD_TILE_Y + ty) * XUD_TILE_X + tx;
    int base = cluster * (1 + XUD_MAX_PER_CLUSTER);
    vec3 low = boxen.bounds[cluster * 2].xyz;
    vec3 high = boxen.bounds[cluster * 2 + 1].xyz;
    vec3 centre = (low + high) * 0.5;
    vec3 half_size = (high - low) * 0.5;
    uint held = 0u;
    int points = int(lights.rig[0].x);
    for (int at = 0; at < points; at = at + 1) {
        vec4 head = lights.rig[XUD_POINT_ROW(at)];
        vec3 delta = abs(head.xyz - centre);
        delta = max(delta - half_size, vec3(0.0));
        if (dot(delta, delta) <= head.w * head.w) {
            if (held < XUD_MAX_PER_CLUSTER) {
                clusters.grid[base + 1 + int(held)] = uint(at);
                held = held + 1u;
            }
        }
    }
    clusters.grid[base] = held;
}
