# `xud/material` — what a surface is made of

Door 1's material value (§8.13): one metallic-roughness model — glTF's `pbrMetallicRoughness`, the
same shape the asset loader will hand over in M6 — plus the unlit face a HUD, a sky or a debug
shape draws with. A `Material` is a plain record you hold, change and pass to a draw; it owns no
GPU memory and knows nothing about pipelines. The engine copies its twelve packed words into the
draw's push constants, so changing a material between two draws is free.

```dux
armor := material.pbr(math.Color { r: 0.8, g: 0.82, b: 0.9, a: 1.0 }, 0.7, 0.35)
armor.lit(math.Color { r: 1.0, g: 0.5, b: 0.0 }, 4.0)
armor.cut(material.Alpha::Opaque, 0.5)
```

Colours are **linear**, like everything the shader sees; the gain on `lit` multiplies the emissive
colour before it joins the frame's light.

## Types

### `Alpha`

```dux
enum Alpha {
    Opaque,
    Mask,
    Blend,
}
```

How a face treats its alpha channel. `Opaque` is the default and the fast path; `Mask` keeps a
face fully opaque or fully gone at `cutoff` (fences, grates, foliage); `Blend` is the transparent
path, which the engine draws last, back to front, with depth writes off — the sorting rule is
§8.13's, not the game's.

### `Material`

```dux
struct Material {
    base: math.Color,
    emissive: math.Color,
    glow: f32,
    metallic: f32,
    roughness: f32,
    alpha: Alpha,
    cutoff: f32,
    bare: bool,
    map: string,
}
```

The whole recipe: base colour, emissive colour times `glow`, the metallic and roughness scalars,
the alpha mode and its `cutoff`, `bare` — the flag `unlit` raises and `is_bare` reads — and the
path of the picture the surface is painted with, empty for a face that samples nothing. Make one
with `pbr` or `unlit`; the fields are readable, but the setters are the spelling that keeps the
clamps honest.

### `WORDS`

```dux
const WORDS: usize = 12
```

How many floats `pack` writes — three `vec4` rows: base colour, emissive-and-glow, and the four
scalars. The shader's push block and the engine's staging math both count from this.

## Verbs

### `pbr`

```dux
fn pbr(tone: math.Color, metal: f32, rough: f32) -> Material
```

The lit material: `metal` is clamped to 0..1 and `rough` to 0.01..1 (a true zero blows the
denominators in the BRDF), the alpha mode starts `Opaque`, and nothing glows. This is the material
a glTF `pbrMetallicRoughness` block becomes; M6's loader fills exactly these fields.

### `unlit`

```dux
fn unlit(tone: math.Color) -> Material
```

The face that ignores every light: the shader sees `bare` and answers with `tone` straight to the
HDR target, where the tonemap pass will still curve and encode it. The sky, particles, debug
geometry and the overlay all draw with one; `is_bare` tells you a material said this.

## Methods

### `lit`

```dux
fn lit(self: *Material, tone: math.Color, gain: f32)
```

Sets the emissive colour and its gain — what a screen, a lamp housing or a magic sword adds to the
light around it. Past the bloom threshold (M8) this is what makes a surface halo; in M5 it goes
into the frame as raw HDR and simply reads as a bright face.

### `cut`

```dux
fn cut(self: *Material, mode: Alpha, edge: f32)
```

Sets the alpha mode and the `Mask` cutoff in one stroke, because a `Blend` face ignores `edge` and
a `Mask` without one is a coincidence waiting to happen. `edge` is compared against the alpha the
draw carries — 1.0 for the solid shapes of M5, a texture's channel later.

### `is_bare`

```dux
fn is_bare(self: *Material) -> bool
```

Whether this material asked to skip the lighting maths — true exactly for `unlit` faces. The
engine reads it to pick the pipeline variant; a game can read it to assert its HUD never started
being shaded.

### `looked`

```dux
fn looked(self: *Material, asset: string)
```

Names the picture this surface asks to be painted with, by the path the asset cache keys it under
(§9.1) — `assets/face.png`, or the name a `.glb` gave an image it packed inside itself. The
material owns no pixels: when the draw is recorded the rig's texture table answers with the slot
the fragment samples (§8.9), and a path nobody loaded leaves the material's own colour standing.
`""` is no map at all, which is what `pbr` and `unlit` start with.

### `pack`

```dux
fn pack(self: *Material, dst: []f32)
```

Writes the material's twelve words — base RGBA, emissive RGB with the glow in the fourth slot,
then metallic, roughness, the alpha mode as a word (0 opaque, 1 mask, 2 blend) and the cutoff —
into the first `WORDS` slots of `dst`. The engine's handoff to the push block; the row order is
the shader's, so change one and you must change the other.
