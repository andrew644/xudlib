# `xud/overlay` — the stat line, one call deep

**Upgraded at M8.** `overlay.text` is now one line over `xud/text`: it draws with the built-in
plain face through the atlas, the same pipeline every other word in the frame uses. Between
`g.begin_frame()` and `g.end_frame(cam)` the batch is open and `text` writes into it. Like
`xud/shapes`, it is a per-frame draw list: no font handles, no layout objects, no free.
Coordinates are screen pixels — x from the left, y from the top.

`xud/game` hangs its own stat line at the top-left corner — fps, extent, and the `xud/stats`
fields (draws and batches, pipelines total and new, staging bytes, validation messages, the
adapter and its API version) — so every game has a clock, a resolution and the engine's own
numbers before it asks for one.

```dux
g.begin_frame()
overlay.text(8.0, 50.0, "hello", math.GOLD)
g.end_frame(cam)
```

## Drawing

### `text`

```dux
fn text(x: f32, y: f32, words: string, tone: math.Color)
```

Writes `words` with its top-left at (`x`, `y`) pixels, in `tone` (linear color; alpha is
honored). Lowercase arrives as uppercase — the plain face is 5x7 capitals scaled by two, and
a letter it does not carry is skipped without disturbing the spacing. The whole frame's
letters ride to the GPU as one batch and one draw call. With no `xud/text` sheet forged (or
no frame open), `text` is a quiet no-op.

For a real font, an aligned run, or a measurement, use `xud/text` directly.
