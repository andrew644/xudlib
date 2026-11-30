# `xud/gfx` — the drawing surface

**Door 2's published surface as of M2.** Open a renderer with no window, ask it for a frame of a
fixed size, draw into it, read the pixels back. It is the path the tests and the render tools
drive, and it is the whole of what exists today: the window, the swapchain and the frame loop are
M3 (§16), and the scene behind `frame` is still the M2 triangle rather than anything a game draws.

A program imports one module:

```dux
import "xud/gfx"
```

Everything is single-threaded. One renderer per thread; nothing here takes a lock, and Vulkan's
external-synchronization rules are satisfied by there being one thread at all.

```dux
made := gfx.headless(true)
renderer := match made { Ok(r) => r, Err(why) => panic("no device") }
picture := match gfx.frame(&renderer, 64, 64) { Ok(f) => f, Err(why) => panic("no frame") }
gfx.draw(&renderer, &picture)?
bits := gfx.pixels(&renderer, &picture)?
gfx.save_png(&picture, "out/shot.png", bits)
del(bits)
gfx.destroy_frame(&renderer, &picture)
gfx.destroy(&renderer)
```

## Types

### `Renderer`

```dux
pub struct Renderer {
    inner: *core.Gfx,
}
```

One `VkInstance` and one `VkDevice`, plus the entry-point tables loaded for each (§8.2). `headless`
makes one and `destroy` buries it; `inner` is an implementation detail and is not part of the
surface, so treat a `Renderer` as an opaque handle rather than a record to reach into.

It is a value that holds one pointer. Copying one gives two names for the same device, which is
harmless until `destroy` runs — after that every copy dangles. Keep one per thread and pass `&`
where a function wants it, as the example does.

### `Frame`

```dux
pub struct Frame {
    target: *core.Target,
    parts: *core.Tri,
}
```

One offscreen colour attachment and the geometry drawn into it, both owned. Behind the two pointers
sit an image and its view, a render pass's worth of pipeline state, two shader modules and two
buffers (vertex plus staging). `frame` allocates all of it, `destroy_frame` releases all of it, and
a `Frame` must be destroyed before the `Renderer` that made it — the Vulkan objects go first, the
host blocks after.

The dimensions are fixed when the frame is made. A resize is a new `Frame`, not a call.

## Lifecycle

### `headless`

```dux
pub fn headless(validate: bool) -> Result<Renderer, error.Error>
```

Creates an instance, picks a physical device and wakes a logical one, asking for no surface, no
display server and no window — which is why the gate runs on a box with none of the three. The
physical device is chosen by type: discrete beats integrated beats virtual, and anything short of
**Vulkan 1.3** is skipped, because §8.1 makes 1.3 the floor and dynamic rendering plus
synchronization2 are used unconditionally. The entry-point tables are loaded here, once; a missing
entry point is a verdict at this call, not a null pointer later (§8.2).

`validate` turns on `VK_LAYER_KHRONOS_validation` and `VK_EXT_debug_utils`, and installs a
messenger that counts what it is told (§8.15). Turn it on in tests; a validation layer that is not
installed makes the instance fail to create rather than quietly dropping the layer, so this is the
flag that says "I want the complaints".

Fails with `Error::Unsupported` when no physical device speaks 1.3 or none offers a queue family
that draws, `Error::Vk` when the instance or the device refuses, and `Error::OutOfMemory` when the
host says no.

### `destroy`

```dux
pub fn destroy(renderer: *Renderer)
```

Waits for the device, then destroys it and the instance with it, and frees what `headless`
allocated. Not fallible by design: the wait is `vkDeviceWaitIdle`, whose only interesting failure
is a lost device, and a lost device has nothing left to destroy.

Every `Frame` made from this renderer must already be gone. Outstanding frames leak a device
handle's worth of Vulkan objects, which the validation layer will report loudly at teardown.

## Frames

### `frame`

```dux
pub fn frame(renderer: *Renderer, width: u32, height: u32) -> Result<Frame, error.Error>
```

Makes a colour attachment of `width` × `height` in `B8G8R8A8_UNORM`, optimal tiling, device-local,
usable as a colour attachment and as both ends of a copy, with a view over it — and the geometry
drawn into it. The viewport and scissor are the full size, so the M2 triangle spans the frame.

Two allocations and the Vulkan objects behind them: a caller that asks for a frame owes
`destroy_frame`, in that order. `Error::Unsupported("no memory type carries the bits this
allocation wants")` is the unusual one and means the device has no memory that is both device-local
and fits the usage; `Error::OutOfDeviceMemory` and `Error::Vk` cover the API saying no more plainly.

### `destroy_frame`

```dux
pub fn destroy_frame(renderer: *Renderer, made: *Frame)
```

Destroys the pipeline, the layout, the shader modules, the buffers, the view and the image, then
frees the two host records. It does not wait for the device, so the draws that touched this frame
must already have finished — every `draw` returns after its fence has passed, so today that is
automatic. After the call the `Frame` names nothing; do not draw with it again.

## Drawing

### `draw`

```dux
pub fn draw(renderer: *Renderer, made: *Frame) -> Result<(), error.Error>
```

Records one frame, submits it and waits for it. The whole sequence is: a layout transition into
colour-attachment-optimal, a clear to linear `(0, 0, 1, 1)`, one `cmd_draw` of three vertices, a
layout transition back out and a transfer barrier for the geometry. Recording goes through a
one-shot command pool that is created, used and freed inside the call; the fence wait at the end
means that when `draw` returns the pixels are in the image and the frame is over.

What it draws is the M2 fixture, not a scene: three vertices at `(-0.5, -0.5)`, `(0.5, -0.5)` and
`(0, 0.7)` — a triangle covering the middle of the frame — through `vs/model` and
`fs/model_unlit`. The 80 bytes of push constants are an identity `view_proj` in the first sixteen
`f32` and a flat red `base_colour` in the last four, matching what the two sources declare. M4
replaces the fixture with the door-1 draw list; the signature is expected to survive it.

Fails with the `Error::Vk` of whichever call said no; `Error::Internal("the fence outlived its
second")` when the wait times out after a second, which in practice means a hung driver.

### `pixels`

```dux
pub fn pixels(renderer: *Renderer, made: *Frame) -> Result<[]u8, error.Error>
```

Copies the frame into host-visible memory and returns `width * height * 4` bytes, row-major from
the top left, **RGBA**. The image itself is `B8G8R8A8`, so the copy is swizzled on the way out and
the first byte of a pixel is its red. Values are display-encoded — the shader applies the sRGB
curve on the way to the attachment (§6 §6.6), so `255` is full white, not linear 1.0 — and no
un-projecting is done here.

The slice is allocated and belongs to the caller: `del` it when finished, or it is reported by the
leak bookkeeping at exit (§13.4). Reading the same frame twice allocates twice.

### `save_png`

```dux
pub fn save_png(made: *Frame, path: string, rgba: []u8) -> bool
```

Writes `rgba` to `path` as an 8-bit RGBA PNG, using the frame only for its `width` and `height`.
`rgba` must be at least `width * height * 4` bytes — exactly what `pixels` hands back — and is
taken as-is, already encoded. Answers `false` when the encode or the write failed; it does not
report which, because the only useful response is to look at the path and try again. Nothing here
touches the device, so a picture can be re-saved from bytes alone without a renderer.

## Diagnostics

### `validation_messages`

```dux
pub fn validation_messages(renderer: *Renderer) -> u32
```

How many times the validation messenger has spoken since the process started (§8.15). Every render
case ends with `assert(gfx.validation_messages(&renderer) == 0)`: warnings count, and a case that
draws a correct picture *and* earns a complaint is a case that will break when the layer tightens.

Two honest wrinkles. The counter is process-wide, not per renderer, so with two renderers open it
is the sum of both — this is why the argument is ignored, and why the number is read once, at the
end, from a case that opened one renderer. It never resets; a program that wants a delta reads it
twice and subtracts.

## Not yet

The windowed path — surface, swapchain, resize, `should_close` — is M3, and it arrives beside
`headless` rather than replacing it, so the headless case keeps running. Depth, MSAA, real
materials and the draw list are M4 and M5. Until then `draw` draws one triangle and `Frame` is the
closest thing to a pass that exists.

One rough edge a caller meets immediately: the `error.Error` these signatures name lives in
`src/vk/error`, below the `xud/` line (§5), because door 1 has no error module of its own yet. A
game that wants to `match` a failure rather than `panic` on it has to import past the boundary for
now; §17 raises where that type should live.
