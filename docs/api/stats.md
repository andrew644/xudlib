# `xud/stats` — the frame, counted

**New at M9.** The counters the engine keeps of itself: draws, batches, pipelines, staging bytes,
frames, validation messages, and the adapter it is running on. Every field is a plain function
that takes nothing and answers a number, so a test can call them without an overlay, a window or
a stat line (§11, §13.5) — `case_wheel.dux` asserts against this module the same way the overlay
line is written from it. The counts are process-wide, not per device: `frames`, `staging` and
`pipelines_new` reset at each frame start, the rest are totals since the process began.

Numbers arrive before the picture: a field read between `begin_frame` and `end_frame` reports the
frame in progress, and the overlay line in `xud/game` is assembled before that frame's own text
batch is counted, so the text the stat line draws is never in its own numbers.

## Frame counts

### `frames`

```dux
fn frames() -> u64
```

Frames begun since the process started. A frame counts when its first writes land — the
graph's `scene.land`, or the moment a simple scene opens — and a frame skipped before it
opened (an image that never arrived) is not in the total.

### `draws`

```dux
fn draws() -> u64
```

`vkCmdDraw` and `vkCmdDispatch` calls the engine has recorded since the process started — every
draw the shapes kit, the text atlas, the post chain and the escape hatch have issued. Since the
counts are host-side at record time, a frame recorded but never submitted is still counted.

### `batches`

```dux
fn batches() -> u64
```

Pipeline binds since the process started — the state changes that separate one draw batch from
the next. A frame that binds one pipeline and draws fifty times is one batch; one that
flip-flops between two pipelines fifty times is fifty.

### `instances`

```dux
fn instances() -> u64
```

Instances drawn through the instanced path (§10.3) since the process started. A field of three
hundred cubes that survives the cull counts three hundred, in one draw.

### `instanced_saved`

```dux
fn instanced_saved() -> u64
```

The draws the instanced path did *not* have to record: each field of `n` instances saves
`n - 1`, and each baked shape record folded into its neighbour's vertex range saves one more —
`folded()` counts that second kind on its own. `draws() + instanced_saved()` is what an engine
without instancing or run folding would have drawn.

### `folded`

```dux
fn folded() -> u64
```

Shape-shelf records that rode a neighbour's draw instead of issuing their own: same pipeline,
same vertex buffer, same material, laid end to end in the frame arena. A 2 000-cube field of one
tone folds to a single `vkCmdDraw` and counts 1 999 here.

### `scene_draws`

```dux
fn scene_draws() -> u64
```

The draws the *world* cost — the shape kit's and the model batch's, main and shadow passes,
instanced or folded — without the engine's fixed graph (cull dispatch, post chain, overlay) that
`draws` also counts. §14's draw-call budget is measured against this: a 2 000-object static
scene owes ≤ 8.

## Pipeline counts

### `pipelines`

```dux
fn pipelines() -> u64
```

Graphics and compute pipelines created since the process started, through the pass builder or
the engine's own fixtures. Destroyed pipelines do not leave the total: this is what was born,
not what lives.

### `pipelines_new`

```dux
fn pipelines_new() -> u64
```

The `pipelines` count for the current frame alone: it zeroes at each frame start, so a
non-zero value during play means a pipeline cache miss — the number that tells you a shader is
being compiled mid-game.

## Bytes and complaints

### `staging`

```dux
fn staging() -> u64
```

Bytes written into staging buffers for the current frame — vertex uploads, glyph atlas rows,
whatever else rides host memory on its way to the device. Zeroes at each frame start.

### `validation`

```dux
fn validation() -> u64
```

Messages the validation layer has delivered through the debug messenger since the process
started, errors and notes alike. With validation off (a renderer woken with `validate: false`)
no messenger exists and the answer is forever zero.

## The machine

### `adapter`

```dux
fn adapter() -> []u8
```

The chosen physical device's name, as the driver spells it — no trailing NUL, not UTF-8-checked.
Each call copies; the caller owns the slice and frees it. Empty before any renderer has been
woken, and it keeps answering after `destroy`: the name outlives the device it described.

### `api`

```dux
fn api() -> u32
```

The adapter's `apiVersion` in the Vulkan spelling — major in bits 22 and up, minor in bits 12
through 21, patch in the low 12. Zero before any renderer has been woken; decode it with
`api >> 22` and `(api >> 12) & 0x3FF` for a `1.3`-style label.
