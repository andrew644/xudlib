# ifndef XUD_MAPS_GLSL
# define XUD_MAPS_GLSL

// The rig's texture table (§8.9, xud/gfx/maps): one array of combined image
// samplers bound once into the scene's set, and a material that names the
// slot it samples. A slot of -1 means no map at all, and the answer is the
// white that leaves the material's own colour standing.

#define XUD_MAPS 16

layout(binding = 5) uniform mediump sampler2D xud_maps[XUD_MAPS];

vec4 xud_paint(int slot, vec2 uv) {
    if (slot < 0) {
        return vec4(1.0, 1.0, 1.0, 1.0);
    }
    return texture(xud_maps[clamp(slot, 0, XUD_MAPS - 1)], uv);
}

#endif
