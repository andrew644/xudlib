# TODO

The road to 1.0 (§16's closing paragraph). Done since M9: the whole of the old todo list,
every `⚑` out of the design, the collision maths, the solid shelf, instanced draws, the collision ports, the transform hierarchy, the mesh authoring, the picking pair, the heightmap ground, the mesh cast, and 23 of xudlibc's 24 examples ported — see
[`examples/README.md`](examples/README.md).

- §14's budgets, on this box's own GPU (`ADMIN.md`: the Iris Xe is reachable and is what the gate
  selects; the numbers below are its own measurements, not llvmpipe's).
- Draw calls: 4 012 per frame for the 2 000-cube scene against a limit of 8. `shapes.cube` pushes
  one unlit batch per call; the cube shelf needs §10.3's instanced path with the tone as a
  per-instance attribute, the way `models_instanced_field` already does for nodes.
- Door-1 CPU per frame: 43 ms measured as wall time around `begin_frame`/`end_frame`, which
  includes the present's wait for the GPU. The budget is the CPU's own share — measure the CPU's
  share, then the 1.5 ms verdict means what §14 says it means.
- Binary: 3.61 MB debug, 2.16 MB stripped, limit 1.5 MB. 1.69 MB of `.text` survives `strip`; the
  SPIR-V tables and miniaudio's whole codec family (FLAC alone is ~60 KB in one function) ride
  along. Needs section GC at link, and the codecs pruned to what `xud/audio` decodes.
