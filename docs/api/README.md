# xudlib's published surface

`xud/` is the engine's public face (§5): a game writes `import xud.<name>` and reaches nothing
else. R4 put both doors under one rule — a published declaration is a documented one, from the
commit that added it — and `AGENTS.md` keeps comments out of the code, so the documentation a
public declaration owes lives in this directory instead of above it in the `.dux` file.

[`tools/doccheck`](../../tools/doccheck) is the half that makes that stick. It reads every public (not `private`)
declaration in `xud/*.dux` and fails the build (§13.1, ring 4) unless:

| Check | What fails it |
|---|---|
| The module has a row below | a new `xud/<name>.dux` with no row, in either state |
| A `documented` module names `docs/api/<name>.md` | a missing or misplaced reference file |
| Every public declaration has a `` ### `name` `` heading | a public name nobody wrote down |
| Every heading names a live declaration | prose left behind by a rename or a removal |
| Every heading carries real prose | a bare heading, or a signature with no sentence under it |

`tools/doccheck --self-test` tests the checker itself, and the gate runs it first.

## The modules

| module | state | note |
|---|---|---|
| `xud/light.dux` | documented | M5's frame lights — ambient, a sun, bulbs and cones: [light.md](light.md) |
| `xud/model.dux` | documented | M6's assets — paths in, meshes and textures out: [model.md](model.md) |
| `xud/ground.dux` | documented | §10.4's heightfields — the ground's mesh and its bilinear height: [ground.md](ground.md) |
| `xud/nodes.dux` | documented | §10.1's transform hierarchy — places, turns, one draw per run: [nodes.md](nodes.md) |
| `xud/text.dux` | documented | M8's letters — faces, the atlas, one batch: [text.md](text.md) |
| `xud/material.dux` | documented | M5's surface recipe — PBR, unlit, alpha: [material.md](material.md) |
| `xud/overlay.dux` | documented | door 1's stat line: [overlay.md](overlay.md) |
| `xud/args.dux` | documented | the command line, read back: [args.md](args.md) |
| `xud/audio.dux` | documented | door 1's sound — engine, buses, spatial: [audio.md](audio.md) |
| `xud/game.dux` | documented | door 1's top-level loop: [game.md](game.md) |
| `xud/shapes.dux` | documented | door 1's draw list: [shapes.md](shapes.md) |
| `xud/stats.dux` | documented | the frame, counted — draws, batches, pipelines, staging: [stats.md](stats.md) |
| `xud/camera.dux` | documented | M4's record of numbers and four verbs: [camera.md](camera.md) |
| `xud/gfx.dux` | documented | the M2 drawing surface, and M3's window, swapchain and frame loop: [gfx.md](gfx.md) |
| `xud/input.dux` | documented | M3's input states — held and edges, no events: [input.md](input.md) |
| `xud/math.dux` | documented | M1 shipped the code and its tests; the names froze in M4 and the reference was written against the frozen set |

A row says `documented`, `deferred to M<n>`, or `dropped`. `duxc test` and the render cases cannot
see whether a name is written down, so this table plus ring 4 is what R4 is made of; the risk it
covers is the one §19 names — door 2 documentation lagging door 2 code.

## Writing an entry

One entry per declaration: a `### \`name\`` heading, the signature in a fenced `dux` block, then
prose. What a caller needs is what counts, not how much — what it hands back, who owns the memory
it made, what it does when it fails, what it does not do yet. Where a name is a placeholder for
something a later milestone replaces, say so; a caller who knows a surface is provisional can plan
around it, and one who does not is writing a game on top of M2's fixture scene.
