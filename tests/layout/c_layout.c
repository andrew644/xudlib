/* The C side of the layout gate (tools/layout_gate.sh).
 *
 * These are the records a staging buffer holds, spelled in C. xud/math's
 * records have to have the same bytes: a Vec3 or a Mat4 is copied into a
 * buffer with no conversion in between, so a padding difference is a frame
 * drawn in the wrong place, not a compile error. Two independent spellings,
 * compared — that is the whole test, so neither side shares a line with the
 * other and the output has to match one field at a time.
 *
 * std140's own 16-byte rule for a `mat4` inside a uniform buffer is the
 * buffer layout's business (design/08c), not these records': what matters
 * here is that a Dux `Mat4` is the same 64 bytes in the same order.
 */
#include <stddef.h>
#include <stdio.h>

typedef struct {
    float x, y;
} vec2;

typedef struct {
    float x, y, z;
} vec3;

typedef struct {
    float x, y, z, w;
} vec4;

typedef struct {
    float m[16];
} mat4;

typedef struct {
    float r, g, b, a;
} colour;

typedef struct {
    unsigned int x, y, z;
} uvec3;

typedef struct {
    int x, y, z;
} ivec3;

/* A record that mixes widths: the padding rule is what a hand-written
 * uniform layout turns on. */
typedef struct {
    unsigned char flag;
    vec3 centre;
    float radius;
} padded;

#define ROW(name, type, field)                              \
    printf("%s %zu %zu %zu\n", name, sizeof(type),          \
           _Alignof(type), offsetof(type, field))

int main(void) {
    ROW("Vec2", vec2, y);
    ROW("Vec3", vec3, y);
    ROW("Vec4", vec4, y);
    ROW("Mat4", mat4, m[15]);
    ROW("Color", colour, a);
    ROW("UVec3", uvec3, z);
    ROW("IVec3", ivec3, z);
    ROW("Padded", padded, radius);
    printf("centre 0 0 %zu\n", offsetof(padded, centre));
    return 0;
}
