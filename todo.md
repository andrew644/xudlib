# TODO

- `xud/stats` (§11, §13.5): the overlay shows fps and extent only. The full field set —
  draw calls, batches, pipelines total and born-this-frame, validation messages, staging
  bytes, adapter name and API version — owes a `stats` module whose fields are functions
  callable without the overlay, and the overlay lines grow to match.
- `xud/text` kerning (§11): advances come from hmtx alone; `stbtt_GetCodepointKernAdvance`
  is never called, so pairs like AV sit wide in real fonts.
- `xud/text` atlas flush is whole-atlas: every face arrival re-writes 4 MB of staging bytes
  and copies 2048 x used rows. Limit both to the dirty rows past `used_row`.
- `xud/text` lane staging costs 3 x (4 MB + 256 KB) host-resident for the atlas + batch
  copies. One shared atlas staging lane sized to the used rows would drop ~12 MB.
- `case_text` leans on a system font (`/usr/share/fonts/Adwaita/...`) with a plain-face
  fallback, so the stb path may skip quietly on a bare box. Mint a small fixture .ttf into
  `out/` (or vendor one) so the ttf route always runs.
- §8.12 names the escape hatch `target.create`, `pass.begin/end`, `pass.insert_after(main,
  my_pass)`; door 2 ships `graph.create_target`, `graph.begin/end`, `graph.run_after`.
  Reconcile: either the docs adopt the shipped names or the module grows them as aliases.
- `xud/game` still drives the M4 single simple pass; the fixed six-pass graph with the
  overlay pass rides only in headless cases (post.run + `scene.begin_overlay`). Moving the
  game loop onto the scene graph is M9's frame-budget job.
