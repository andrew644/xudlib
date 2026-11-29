# xudlib design · §8 Door 2: shaders

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§8.11**.

### 8.11 Shaders

GLSL 450 (`#version 450core`), Vulkan semantics, one entry point each, compiled ahead of time:

```
shaders/
  lib/     common.glsl   lighting.glsl   brdf.glsl   shadow.glsl   sampling.glsl
  vs/      model.glsl  sprite.glsl  sky.glsl  text.glsl  outline.glsl
  fs/      model_pbr.glsl  model_unlit.glsl  bloom_down.glsl  bloom_up.glsl  tonemap.glsl  fxaa.glsl
  cs/      cluster_build.glsl  cull_meshlet.glsl   (later)
  build.sh      glslangValidator -V -S <stage> -o ../spirv/<name>.spv
  validate.sh   spirv-val ../spirv/*.spv
```

No runtime compilation, no `VK_EXT_shader_object`, no GLSL→SPIR-V inside the engine. No
`spirv-reflect` either: descriptor bindings are **declared in Dux** next to the pipeline that
uses them, so a shader's binding numbers are a source file's fact and not a header's guess
(that is also why a missing `spirv_reflect.h` is not a blocker in §3).

Where the SPIR-V bytes live was `[Q-10]`; **R2 settles it** — the language item that made option (1)
impossible is delivered by M0, so the preferred answer is now simply the answer. Recorded with the
alternatives, because the reasoning is the interesting part:
1. **A generated Dux source file** (`spirv_table.dux`: `const MODEL_PBR: [u32; N] = &[…]`),
   produced by `shaders/build.sh` from the `.spv` files → zero file-system dependency at run time,
   one binary, tests cannot forget to copy a directory. Needs L-5 (`const`/`global` arrays), which
   M0 delivers. **← v1 takes this.**
2. **Runtime load from a directory** (`assets/shaders/`) resolved relative to the executable —
   works today (verified: reading a file through C stdio into a `[]u8` and slicing it), and kept as
   the *debug override* so a shader can be swapped without a rebuild: the `--shader-dir` flag and
   the `XUD_SHADER_DIR` environment variable.
3. **A generated C header** (`spirv_gen.h` with `static const uint32_t MODEL_PBR[]` and a
   `static inline` accessor) — the workaround this document originally chose, and **deleted by R2**.
   Kept here as evidence of what the workaround cost, and because the probe that validated it
   (`magic=119734787 word3=3735928559 words=4`) is the same probe that now checks the Dux-side
   table's first word (§13.2). If L-5 slips inside M0, this route is a two-hour retreat, not a
   redesign: `src/vk/shader.dux` hands out `ShaderModule`s and does not care where the words came
   from.

Specialisation constants carry the variants that are not worth a second shader source: alpha mode,
has-skinning, has-normal-map, cascade count, light count. One source, a family of pipelines —
this is what keeps §8.8's cache from becoming a combinatorial problem.

