# TODO

The road to 1.0 (§16's closing paragraph). Done since M9: the whole of the old todo list,
every `⚑` out of the design, the collision maths, the solid shelf, instanced draws, the collision ports, the transform hierarchy, the mesh authoring, the picking pair, the heightmap ground, the mesh cast, and 23 of xudlibc's 24 examples ported — see
[`examples/README.md`](examples/README.md).

- §14's budgets, on this box's own GPU (`ADMIN.md`: the Iris Xe is reachable and is what the gate
  selects; the numbers below are its own measurements, not llvmpipe's).
- Draw calls: 15 per frame for the 2 000-cube scene against a limit of 8. §10.3's instanced path
  is in — shapes of a kind and a material gather into a troupe and draw once, main pass and shadow
  sheets alike — and the shelf's arena bakes its six units once at the vertex buffer's tail.
  4 012 became 15; the rest are the frame's own passes: the shadow sheets, the cull, the post
  chain, the overlay, and one instanced troupe draw to call its own.
- Binary: 3.61 MB debug, 2.16 MB stripped, limit 1.5 MB. 1.69 MB of `.text` survives `strip`; the
  SPIR-V tables and miniaudio's whole codec family (FLAC alone is ~60 KB in one function) ride
  along. Needs section GC at link, and the codecs pruned to what `xud/audio` decodes.
