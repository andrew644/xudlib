# xudlib design · §9 Assets: formats, and glTF

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§9 – §9.2**.

## 9. Assets

### 9.1 Formats, and what decodes them

The engine is 3D, so glTF is the document format and everything else is a texture or a sound.

| Kind | Formats in v1 | Decoder | Where it comes from |
|---|---|---|---|
| Model | **glTF 2.0** (`.gltf` + sidecars, `.glb`) | `cgltf` (single header, MIT) | **vendored**: `src/native/cgltf.h` — v1.15 from `jkuhlmann/cgltf` (R3) |
| Texture | PNG, TGA, HDR, BMP, JPG, PSD, PIC, PNM | `stb_image` | system (`/usr/include/stb/stb_image.h`, v2.30) |
| Texture write (screenshots, golden images) | PNG, TGA, BMP | `stb_image_write` | system (`/usr/include/stb/stb_image_write.h`, v1.16) |
| Font | TTF (and OTF with truetype glyf tables) | `stb_truetype` | system (`/usr/include/stb/stb_truetype.h`, v1.26) |
| Sound | WAV (uncompressed), OGG/Vorbis and FLAC through the backend | `miniaudio` | **vendored**: `src/native/miniaudio.h` (R3, R7) |
| Later | KTX2 + Basis Universal, `.mesh` (cooked), `.xudasset` | a tool (§9.4) | out of v1 |

R3 makes the repo self-contained for the two things a game cannot work around: a model file and a
sound device. Cloning xudlib and running `duxc build` needs no package manager, which is the same
argument §1 makes for "no asset pipeline required" applied to headers. `ADMIN.md` no longer asks for
`cgltf` or `miniaudio`; it still records what is installed, because §3 is a measurement and not a
wish.

The single-header constraint is not style. Dux's C interop crosses functions, structs, enums and
`static inline` code; it does not cross C++ (which rules out VMA and any ImGui build) whatever the
milestone. Unions and function-pointer typedefs are the two things M0 adds to the importer (§15
L-2, L-3), and after M0 a header may use both — which is why §9.2's cgltf allocator callback becomes
an option rather than a blocker.

### 9.2 glTF: the mapping, and the one callback problem

`cgltf` parses into a struct tree the engine walks once, at load. The mapping:

| glTF | xudlib |
|---|---|
| `mesh.primitives[]` | one draw record per primitive, each with its own `MatHandle`; one vertex buffer per primitive sharing the §8.10 interleaved layout |
| `accessor` (byte offsets/strides) | copied into a staging block, then one `vkCmdCopyBufferToImage`-equivalent per buffer; accessors are never pointed at from the GPU |
| `material` | `material.pbr{..}` + `set_alpha` from `alphaMode`/`alphaCutoff` + texture slots → `TexHandle`s |
| `texture` + `sampler` | `TexHandle` (mips generated once at upload) + one of the three samplers, or a per-texture override |
| `node` hierarchy | the scene transform tree (§10.1): TRS or a `matrix`, local, right-handed |
| `scene` / default scene | `Scene` — a flat drawable list plus the node tree it indexes |
| `skin` + `joint` + `animation` | M7: joint matrices into a per-model storage buffer, skinning in the vertex shader, `LINEAR`/`STEP`/`CUBICSPLINE` input samplers |
| `extensions` | `KHR_texture_transform` (subset), `KHR_materials_emissive_strength`, `KHR_materials_ior`; anything else is a warning, not a failure |
| `bufferView` pointing at a `.bin` | resolved relative to the document; a `.glb` needs no second file |

**Allocating inside the parse.** After M0, `cgltf_set_allocator` is reachable (L-3 gives Dux the
function-pointer type and the cast), so the parse can allocate out of the frame's arena instead of
the C heap. That is the plan, with two constraints that survive the language fix: the allocator pair
must be `#[no_context]` (a hidden trailing context parameter would make the signature one pointer
wider than the C type), and it must be installed and unwound around one `cgltf_parse` call on one
thread, because a process-global allocator that points into a dead arena is a use-after-free with a
very late birthday. If that pairing turns out to fight the arena discipline, the fallback is the
cheap one this section used to mandate: default allocator, walk into arena-owned records,
`cgltf_free` once — one extra copy of the parsed *metadata*, never of the pixel or vertex bytes.
`src/load/gltf.dux` is the only file that names cgltf either way.

