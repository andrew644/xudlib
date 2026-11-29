# xudlib design · §11 Text and the debug overlay

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§11**.

## 11. Text and the debug overlay

Text exists because a 3D engine without a stat line is hard to debug and a game without a HUD is
hard to play. It does not become a 2D engine (§1.1).

| Piece | Decision |
|---|---|
| Rasteriser | `stb_truetype` through cinterop: `stbtt_ScaleForPixelHeight`, `GetGlyphBitmap`, `GetFontHMetrics` |
| Atlas | one `TexHandle`, 2048², `R8_UNORM`, rows packed by height; a codepoint is inserted on first use, and the glyph record `{ u0,v0,u1,v1, bearing_x, bearing_y, advance }` lives in a per-font table |
| Layout | advance + `letter_spacing` + `line_spacing`, explicit `\n`, word wrap on a width, tab = 4 spaces. **No shaping**: no kerning pairs beyond `GetKerning` when present, no ligatures, no bidirectional text (`[Q-16]`) |
| Draw | one dynamic vertex buffer (quad per glyph, four vertices, index buffer reused), one unlit pipeline, set-1 uniform with the atlas + colour, drawn in the overlay pass with the pixel-space projection §8.12 pass 5 defines |
| API | `text.load(path, pixel_height) -> Result<Font, Error>`, `g.draw_text(font, x, y, s)`, `g.draw_text_aligned(font, rect, s, align)`, `g.measure(font, s) -> Vec2`, `g.text_width(font, s) -> f32` |
| Default font | a small baked bitmap font (ASCII 32–126, 8×16) compiled in, so `g.stats()` works before any font file is found — this matters because the overlay is the tool that tells you the font failed to load |

The overlay (`g.show_stats = true`) prints, in the default font, one line per stat group: fps and
frame ms (CPU/GPU), resolution and sample count, adapter name and apiVersion, draws/batches/
instances, pipelines (total, created this frame), arena and staging bytes, handle table live
counts, and validation error count. Every field comes from a `stats()` function that a test can
call without the overlay (§13.5). No immediate-mode UI toolkit: ImGui is C++, which the interop
rules exclude (§9.1), and a stat line does not need a widget library (`[Q-20]`).

---

