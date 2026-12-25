# `xud/text` — faces, the atlas, the batch

**M8's door 1 (§11).** One 2048² R8 coverage atlas serves every face in the game: a .ttf is
read through stb_truetype at load and baked in one shot; the built-in plain face — 5x7
capitals scaled by two, the same table the M4 overlay carried — is drawn into the atlas at
forge so a stat line works before any font file is found. Glyphs come back as quads through
one pipeline: position in pixels, uv into the atlas, colour riding per-vertex so a whole
frame's words — every face, every tone — leave as one draw call.

The frame calls three functions, in this order:

```dux
g.begin_frame()                      // the game loop calls text.begin(w, h) itself
text.draw(face, 8.0, 28.0, "1600 x 900", math.SILVER)
g.end_frame(cam)                     // the loop uploads on the spare and paints in the pass
```

`xud/game` does all of this; a second engine-level loop owes the same three calls, the batch
uploaded on the command buffer that submits ahead of the render pass (`text.upload`) and
painted inside it (`text.paint`).

## Forging

### `forge`

```dux
fn forge(gfx: *core.Gfx, format: u32, depth: u32, samples: u32)
```

Opens the sheet: the atlas, the sampler, the pipeline for a pass whose colour format, depth
format (0 for none) and sample count are named. `xud/game` forges it on the swapchain's own
format; headless loops pass what their target uses. Idempotent.

### `bury`

```dux
fn bury()
```

Tears the sheet and its pipelines down. After this nothing draws until the next `forge`.

## Faces

### `plain`

```dux
fn plain() -> i64
```

The handle of the built-in face, baked into the atlas's top rows at forge. Cheap enough to
call per frame; the face is made once.

### `load`

```dux
fn load(path: string, pixel_height: f32) -> Result<i64, error.Error>
```

Reads a .ttf and bakes ASCII 32..126 into the atlas at `pixel_height`; returns the face
handle. The file's bytes stay resident — fifteen faces is the ceiling. Kerning is not baked;
advances come from the hmtx table alone.

## Measuring

### `width`

```dux
fn width(which: i64, words: string) -> f32
```

The pen travel of `words` in pixels — the sum of the advances, including the trailing one.

### `line_height`

```dux
fn line_height(which: i64) -> f32
```

Ascent to descent, in pixels: the height one line of this face occupies.

## Drawing

### `begin`

```dux
fn begin(width: f32, height: f32)
```

Opens this frame's batch on the next in-flight lane (three lanes, three frames) and states
the surface's pixel extent, which is what turns pixel coordinates into clip space.

### `draw`

```dux
fn draw(which: i64, x: f32, y: f32, words: string, tone: math.Color)
```

Appends `words` with its top-left at (`x`, `y`) pixels. The plain face answers capitals only
and maps a, b, c… to their uppercase; a face skips a letter it does not carry without
disturbing the spacing. Overflow past the frame's quads is dropped, not wrapped.

### `draw_aligned`

```dux
fn draw_aligned(which: i64, x: f32, y: f32, words: string, tone: math.Color, anchor: f32)
```

The same run with the anchor chosen: 0.0 puts the left edge at `x`, 0.5 centres on `x`, 1.0
hangs the right edge from it. Same y.

## The frame seam

### `upload`

```dux
fn upload(worker: rawptr)
```

Records into a command buffer that submits ahead of the render pass: the atlas, once, if a
face arrived since the last frame, and this frame's quad batch every frame. Layouts and
barriers are the module's business.

### `paint`

```dux
fn paint(worker: rawptr)
```

Inside the pass: bind the batch, the atlas, the pixel-space matrix, and draw. Call after
`upload`; with an empty batch it is a no-op.
