# ifndef XUD_LIGHTING_GLSL
# define XUD_LIGHTING_GLSL

// The frame's light state as the engine uploads it (§8.13, xud/light): one
// uniform row for the sun and the sky, one storage buffer with every point
// and spot, and the cluster grid the cull pass wrote. The binding numbers
// here are the engine's descriptor layout; both sides are written from this
// file.

#define XUD_MAX_POINTS 64
#define XUD_MAX_SPOTS 16
#define XUD_TILE_X 16
#define XUD_TILE_Y 9
#define XUD_SLICES 4
#define XUD_MAX_PER_CLUSTER 16

layout(std140, binding = 0) uniform Frame {
    vec4 sun_row;      // xyz travel direction, w: 1 when it casts a shadow
    vec4 sun_colour;   // rgb linear, w gain
    vec4 ambient_row;  // rgb linear, w gain
    vec4 camera_row;   // xyz position, w unused
    mat4 cascade_zero;
    mat4 cascade_one;
    vec4 splits;       // x: cascade zero's far, y: cascade one's far (view depth)
} frame;

layout(std430, binding = 1) readonly buffer Lights {
    vec4 rig[];        // xud/light's packed rows: header, points, spots
} lights;

layout(std430, binding = 2) readonly buffer ClusterGrid {
    uint grid[];       // per cluster: a count, then its point-light indices
} clusters;

// A rig row's index for point i (2 vec4s after the one-row header).
#define XUD_POINT_ROW(i) (1 + (i) * 2)
#define XUD_SPOT_ROW(i) (1 + XUD_MAX_POINTS * 2 + (i) * 4)

float xud_attenuate(float distance, float reach) {
    float window = clamp(1.0 - pow(distance / reach, 4.0), 0.0, 1.0);
    return window * window / max(distance * distance, 1e-4);
}

// Which cluster a fragment lives in: screen tiles across, log depth slices
// down. The cull pass fills the same grid from the same camera.
ivec3 xud_cluster_of(vec2 uv, float view_depth, float near, float far) {
    ivec2 tile = ivec2(clamp(uv, vec2(0.0), vec2(1.0)) * vec2(XUD_TILE_X, XUD_TILE_Y));
    float ratio = log2(max(view_depth, near) / near) / log2(far / near);
    int slice = int(clamp(ratio, 0.0, 0.999) * XUD_SLICES);
    return ivec3(tile, slice);
}

int xud_cluster_index(ivec3 cluster) {
    return (cluster.z * XUD_TILE_Y + cluster.y) * XUD_TILE_X + cluster.x;
}

#endif
