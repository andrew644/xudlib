#version 450core

// The fullscreen triangle, spun from nothing but the vertex index. Every
// post pass (tonemap, and the bloom quads once they land) draws three of
// these with no vertex buffer and no attribute.
layout(location = 0) out vec2 uv;

void main() {
    vec2 corner = vec2(float((gl_VertexIndex << 1) & 2), float(gl_VertexIndex & 2));
    uv = corner;
    gl_Position = vec4(corner * 2.0 - 1.0, 0.0, 1.0);
}
