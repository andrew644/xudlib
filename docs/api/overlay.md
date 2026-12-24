# `xud/overlay` — the stat line

**Door 1's text as of M4.** Between `g.begin_frame()` and `g.end_frame(cam)`, the overlay is
open and `overlay.text` writes into it. Like `xud/shapes`, it is a per-frame draw list: no
font handles, no layout objects, no free. The glyphs are a built-in 5x7 face scaled by 2,
drawn as quads through the same kit and the same three in-flight slots the shapes use, in
screen coordinates — x from the left, y from the top, in pixels.

`xud/game` draws one line itself, `NN FPS` at the top-left corner, so every game has a clock
before it asks for one.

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
honored). Lowercase arrives as uppercase — the face is 5x7 capitals, digits, and the
punctuation `. : - + % /`, and a letter it does not carry is skipped without disturbing the
spacing. One call, one draw: the run lands in the frame's arena and goes to the GPU with
everything else the frame recorded. Text draws over the scene (z = 0, depth-tested against a
cleared world) and is never culled.

## The engine seam

### `bind`

```dux
fn bind(gfx: *core.Gfx, made: *letters.Overlay, turn: usize)
```

Opens the overlay on frame slot `turn`, and is called by `xud/game` from `begin_frame` — a
second engine-level loop owes the same call, exactly as `xud/shapes.bind` does. With no
frame bound, `text` is a quiet no-op.

## Not yet

The §11 face — kerning, a real atlas, mouse-position and draw-call counters — grows into
this module; `xud/gfx` publishes the letters' kit for anyone who wants the quads directly.
