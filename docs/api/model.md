# `xud/model` — the asset cache's face

**Door 1's assets as of M7.** A model is a path. `model.load("assets/hero.glb")` reads the file,
decodes it, uploads it and hands back a `MeshHandle`; asking for the same path again asks for
nothing. The cache behind this module owns what it created and frees it at `model.unbind`, newest
first, so a material that sampled a texture is finished with it before the texture goes (§9.3).
There is no cook step, no import step and no build step beyond `duxc build` (§9.4): a `.glb`, a
`.gltf` with its side-car `.bin`, and a `.png` beside them are enough.

```dux
model.bind(engine, rig)
defer model.unbind()

hero := match model.load("assets/hero.glb") {
    Ok(made) => made,
    Err(why) => panic(why),
}

for !g.should_close() {
    kit.open_frame_lit(lit, lane)
    shapes.grid(60.0, 2.0)
    model.draw(lit, lane, hero)
    kit.upload_lit(engine, lit, lane, worker)
    // …begin_main, kit.paint_lit, the tonemap, end_frame
}
```

## Loading

### `MeshHandle`

```dux
type MeshHandle = cache.Handle
```

What a loaded model is worth to a game: a number that means "the row this path opened in the
cache". It is copyable, it is stable for the life of the shelf, and it names nothing on disk —
the bytes, the buffers and the textures are the cache's business, not the game's.

### `bind`

```dux
fn bind(gfx: *core.Gfx, rig: *scene.Scene)
```

Opens the shelf: one cache per program, sitting on the engine `gfx` and the scene `rig` whose
texture table the loaded pictures land in. Call it once after the rig is born and before the
first `load`. Calling it again with the shelf already open changes nothing.

### `unbind`

```dux
fn unbind()
```

Closes the shelf: every model it holds comes down in reverse creation order — the vertex buffers
first, then the pictures they sampled — and the shelf is gone. `model.load` after this fails
until `bind` runs again.

### `nil`

```dux
fn nil() -> MeshHandle
```

A handle that wears nothing: the value a `Node` or a slot holds before anything is hung on it.
It answers `0` to `parts` and draws nothing; it is not an error, just nothing.

### `load`

```dux
fn load(path: string) -> Result<MeshHandle, error.Error>
```

The cache's one door (§9.3): a hit returns the handle the path already opened; a miss reads the
bytes through the engine's single `read_file`, parses them with `cgltf`, decodes every picture
with `stb_image`, uploads the vertices and the mip chains, and only then answers. A load is
between-frames work — it submits its upload and waits for its fence, so it must not be called
while a frame is being recorded. A file that changed under a live shelf is a log line, not a
re-upload: the handle keeps the bytes it came in with until `unbind`.

### `picture`

```dux
fn picture(path: string) -> Result<i32, error.Error>
```

A picture off the disk on its own, into the rig's texture table under the path it came from
(§8.9), for a material the game dresses by hand rather than one a file named. The slot number
comes back; a `material.Material` carrying that same path through `looked` finds it without
asking. Asking for a path twice decodes it once, and pictures a loaded model already brought in
are in the table under those same paths — `model.picture("assets/face.png")` and a document whose
`baseColorTexture` resolves to the same file share one upload.

## Drawing

### `draw`

```dux
fn draw(carried: *kit.Kit5, turn: usize, at: MeshHandle)
```

Records the model's pieces — one per mesh primitive — into the lit kit's batch for frame slot
`turn`. The vertices did not come back across the bus: each piece carries its own device-local
buffer, so a record is a bind, a push block and a draw (§8.10). The pieces take part in the same
frustum cull as the kit's shapes, by the box the loader kept from the file. Like the shape calls,
this is a per-frame call between `open_frame_lit` and `paint_lit`; with no shelf bound it is
quiet.

### `field`

```dux
fn field(carried: *kit.Kit5, turn: usize, at: MeshHandle, poses: []math.Mat4)
```

One model, many poses, one instanced draw per piece (§10.3). Every `math.Mat4` in `poses` is a
copy of the whole model — a model matrix in the author's world — and the whole field costs one
draw call per piece, not one per pose; the instance table rides the scene's set and the vertex
stage picks each copy's matrix by `gl_InstanceIndex`. The poses are copied on the spot, so the
caller's slice may be freed as soon as the call returns. A field larger than the instance table
(4096 matrices a frame) is skipped whole, like any other over-budget upload. `stats.instances()`
and `stats.instanced_saved()` report what the field drew and what it did not have to.

### `author`

```dux
fn author(name: string, words: []f32, tone: material.Material) -> Result<MeshHandle, error.Error>
```

A mesh the program wrote itself (§10.1). `words` is the §8.10 vertex layout in hand — fourteen
words apiece: position, normal, uv, one word of packed joint bytes, four weights, and the pad —
and the whole run uploads as one device-local buffer, under `name`, answered as a handle like
any loaded file. The authored mesh takes part in everything a loaded one does except animation:
`parts`, `bound`, the frustum cull and `field` all read it the same way. Asking for the same
`name` twice answers the first making and reads `words` once, so an example that regenerates a
level by name pays for the vertices the first time only. With no shelf bound the call answers
an error rather than loading into nowhere.

### `parts`

```dux
fn parts(at: MeshHandle) -> []cache.Piece
```

The model's pieces straight from the cache: the vertices on the card, the material the document
asked for, the box the loader kept. `scene.draw` batches nodes through this; a game that wants
the same view for its own draw can take it here. The slice belongs to the cache — read it,
do not free it, and do not keep it across `unbind`.

### `words`

```dux
fn words(at: MeshHandle, piece: usize) -> []f32
```

The host's copy of one piece's vertices — fourteen words apiece, the §8.10 layout — copied out
of the staging block the mesh was uploaded from. This is the CPU's way into a mesh's triangles:
`nodes.pick_ray`'s narrow phase reads pieces through it. The copy belongs to the caller and
must be freed; with no shelf bound, or a piece the handle does not have, the answer is an empty
run. Mapping a mesh costs a call into the allocator, so ask once per gesture, not per mouse
message.

### `painted`

```dux
fn painted(at: MeshHandle, tone: material.Material)
```

Replaces the material of every piece with `tone` — the door-1 answer to "draw that model in my
colours". A piece keeps the picture the document named unless `tone` asks for one of its own with
`material.Material.looked`.

### `pieces`

```dux
fn pieces(at: MeshHandle) -> usize
```

How many records one `draw` adds: one per primitive per node that has a mesh. Zero means the
handle came from a document with nothing drawable in it.

### `bound`

```dux
fn bound(at: MeshHandle) -> math.AABB
```

The box around the whole model, in the world the author left it in. Useful for a minimap, a
selection test, or a debug box; the per-piece boxes the cull reads stay inside the cache.

## Animation

A file's `animations` arrive with the model: each clip is a list of channels, each channel a
keyframe track over one node — `STEP`, `LINEAR` or `CUBICSPLINE`, positions lerp, rotations
slerp, cubics walk the glTF Hermite. Sampling is the CPU's work (§10.2): the sampled bones
land in a buffer the vertex stage reads, and the vertices bend on the card.

### `clips`

```dux
fn clips(at: MeshHandle) -> usize
```

How many animations the model's file left behind. Zero is a normal answer for a static prop.

### `play`

```dux
fn play(at: MeshHandle, clip: usize, seconds: f32) -> Result<(), error.Error>
```

Pose the model at one moment of one clip, seconds from the clip's start — call it before
`model.draw` and the frame's bones are the ones the shader reads. A clip number the file does
not have answers `Malformed`. Playing costs one sampler walk of the channels whose node moves;
nothing on the card is touched until the next draw uploads the bone buffer.

### `animate`

```dux
fn animate(at: MeshHandle, delta: f32) -> Result<(), error.Error>
```

The `hero.animate(dt)` of §4a: walks the clip already playing (the last one `play` named, or
clip 0) forward by `delta` seconds, wrapping at the clip's end. A model with no clips answers
without cost; the pose it had stands until one plays.

## What arrives from the file

| glTF | what the game gets |
|---|---|
| `POSITION`, `NORMAL`, `TEXCOORD_0`, `indices` | the §8.10 vertex: position, normal, uv, joint indices and weights, 56 bytes interleaved; indices resolved at upload because the batch is a triangle soup |
| `nodes[].translation/rotation/scale/matrix` | baked into the vertices by the node the mesh hangs from, via `cgltf_node_transform_world`; a skinned piece stays in bind space — its node is the skeleton's, and the bones carry the world |
| `pbrMetallicRoughness` (factors and `baseColorTexture`) | `material.pbr` with `looked(path)`; the base colour multiplies the picture, as the spec says |
| `emissiveFactor`, `doubleSided`, `unlit`, `alphaMode`, `alphaCutoff` | emissive with a glow of 1, the pipeline's cull choice, the unlit variant, `cut(Mask/Blend, cutoff)` |
| `images[].uri`, GLB image chunks | a slot in the rig's texture table (§8.9), sRGB, mip chain built at upload, keyed by its path or by `<document>#<n>` when it came inside the file |
| `skins[]` | joint nodes and inverse bind matrices; the bind-pose bones upload with the model, so an un-animated skeleton still stands where the author posed it |
| `animations[].samplers/channels` | the clip list `clips`, `play` and `animate` walk |

## Seeing it run

```
duxc run tools/mint.dux                       # out/assets/{hero,tank,puppet}.gltf and face.png
duxc run examples/hello_model.dux             # tank.gltf: two pieces, two materials, one picture
duxc run examples/hello_textured_model.dux    # hero.gltf, dressed by hand, on a mip-mapped floor
duxc run tests/render/case_skin.dux           # the puppet walks: pixels prove the vertex moved
```

`tools/mint.dux` writes the two documents, their side-car `.bin` and a `.png` with plain
computations — the fixtures the model cases and examples read are made by the repository
itself, not kept as opaque blobs in it.

## Not yet

Morph targets are still M7 work waiting behind the samplers, and the scene transform tree
(§10.1) that would let a game move a loaded *rigid* model after it is uploaded — today a
rigid node's world transform is baked into the vertices at load, so a model sits where its
author left it (a skinned one moves through its bones). Metallic-roughness,
occlusion and normal *textures* are read out of the document and reported by the loader but only
the base colour is sampled yet; so are lights and sound. `model.load` of a `.glb` whose chunked
images need a KTX2 transcoder is refused until that codec is vendored (§9.1).
