# xudlib design · §8 Door 2: memory, pipelines, descriptors, resources

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§8.7 – §8.10**.

### 8.7 Memory

No VMA (C++), so a small allocator lives in `src/vk/alloc.dux`, sized by what a game actually
does:

| Path | For | Policy |
|---|---|---|
| `dedicated` | images (via `vkBindImageMemory2` + `RK_dedicated_allocation`), buffers > 8 MiB | one allocation each |
| `buffer_pool` | vertex/index/uniform/storage, device-local | 64 MiB blocks, 256 B-aligned sub-allocation, free-list by size class |
| `staging_ring` | host-coherent uploads | one 32 MiB ring, one allocation, rewound when its fence signals; a write that would wrap takes a new sub-block instead |
| `readback_ring` | screenshots, GPU timestamps, culling results | 8 MiB, always host-coherent, `vkInvalidateCalibrated…`/mapped ranges per use |

Rules: no memory object is ever mapped twice at once; every mapping is unmapped before its block
is freed; the debug build wraps each block with a guard page the way the Dux debug allocator does,
so an out-of-range sub-allocation faults where it happens; `alloc.stats()` reports bytes, blocks
and the largest free run in the overlay. Every path is a pure-ish state machine over byte ranges,
which is why §13.2 can test it hard with no device at all.

### 8.8 Pipelines

- Cache key: `(shader module ids, vertex input layout, per-subpass attachment formats + sample
  count, blend state, depth-stencil, rasteriser, topology, push-constant range, set layout ids)`.
  Built lazily on first use, keyed by a 128-bit hash, with `VK_PIPELINE_CACHE_CREATE_EXTERNALLY_SYNCHRONIZED_BIT` off (single-threaded v1).
- A pipeline is created **once per (material × mesh vertex layout × pass format)**, not once per
  draw. The overlay shows `pipelines: N (M created this frame)`; a frame that creates pipelines is
  a hitch, and the stat line makes that visible rather than felt.
- Pipeline-state crates are out of scope for v1; the serialised `VkPipelineCache` blob is on disk
  (`~/.cache/<game>/pipeline-cache.bin`) — this needs file writing, which is C stdio today
  (§9.5). `[Q-11]` asks how eager the cache should be (warm on load from the asset manifest vs.
  lazy).
- Pipeline statistics and `VK_EXT_host_image_copy` stay off in release.

### 8.9 Descriptors

Three sets, and a plan to make them boring:

| Set | Lifetime | Contents |
|---|---|---|
| 0 | per frame | `sampler2D` array of **all** texture units (bindless-sized, `VK_DESCRIPTOR_BINDING_PARTIALLY_BOUND_BIT`), storage buffers (draw list, instance table, cluster/light grids), one uniform block for view + lights + material defaults |
| 1 | per material | one uniform buffer: base colour, metallic, roughness, emissive, uv transform, texture indices |
| 2 | per pass | shadow maps, HDR scene colour, bloom mips, the cluster grid — whatever that pass reads |

- Push constants carry the per-draw data: model matrix (64 B), material override flag + colour
  (16 B), texture indices (16 B) — **96 of the 128 budget**, so a per-object change never touches
  a descriptor.
- Updates go through `VK_EXT_descriptor_indexing`-style partially-bound arrays updated in place
  (the "hundreds of images, no per-object image-set switch" lesson from xudlibc's roadmap item
  S3.1), plus one pool per frame with a fixed layout. `vkUpdateDescriptorSets` runs on load, not
  per draw.
- A `layout.dux` builds set layouts from a Dux-side description list so no call site hand-writes
  a `VkDescriptorSetLayoutBinding` — and because M0 delivered the union item (L-2), the
  union-typed writes (`VkWriteDescriptorSet`) are built by that same module rather than by a shim.

### 8.10 Buffers, images, samplers

- Vertices: position `float32`, normal `float32`, uv `float2`, colour `float32`, joints
  `ubyte4`+weights `float4` — one interleaved layout for everything, so the pipeline count stays
  sane. Indices `u32` always (a mesh that wants `u16` is a later saving, `[Q-15]`).
- Images: `B8G8R8A8_SRGB` / `R8G8B8A8_SRGB` for colour, `R16G16_SFLOAT` for normal maps,
  `R32G32B32A32_SFLOAT`/`B10G11R11_UFLOAT` for the HDR target, `D32_SFLOAT` for depth
  (`D24_UNORM_S8_UINT` when stencil is asked for). KTX2/Basis is a later import path, not v1.
- Uploads: one staging buffer per asset batch → `vkCmdCopyBufferToImage` with per-layer
  row padding recomputed on the CPU (the classic 4-byte alignment bug gets a test, §13.2).
- Samplers: three hand-made objects (linear-clamp, nearest-clamp, linear-repeat-aniso16) plus a
  per-texture override slot. Filter/wrap are door-1 setters.
- Every resource gets a debug name through `VK_EXT_debug_utils` (the callback and typedef work of
  L-3, landed in M0, is what lets it be written in Dux), so RenderDoc and
  the validation layer speak in `tex:hero_armor` and `pass:main` instead of object addresses. This
  is one of the concrete reasons R2 puts the language work first: the debuggability of the whole
  engine depends on it.

