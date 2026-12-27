# `xud/gfx` — the drawing surface

**Door 2's published surface as of M3.** Open a renderer — with no window at all, or around a
window's surface — ask it for a frame, draw into it, and either read the pixels back or present
them to the screen. The headless path is what the tests and the render tools drive; the windowed
path adds the swapchain, the in-flight wheel and the frame loop. The scene drawn is still the M2
triangle rather than anything a game draws.

A program imports one module:

```dux
import xud.gfx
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
free(bits)
gfx.destroy_frame(&renderer, &picture)
gfx.destroy(&renderer)
```

## Types

### `Renderer`

```dux
struct Renderer {
    inner: *core.Gfx,
}
```

One `VkInstance` and one `VkDevice`, plus the entry-point tables loaded for each (§8.2). `headless`
and `wake` make one and `destroy` buries it; `inner` is an implementation detail and is not part of
the surface, so treat a `Renderer` as an opaque handle rather than a record to reach into.

It is a value that holds one pointer. Copying one gives two names for the same device, which is
harmless until `destroy` runs — after that every copy dangles. Keep one per thread and pass `&`
where a function wants it, as the example does.

### `Target`

```dux
struct Target {
    target: *core.Target,
    parts: *core.Tri,
}
```

One offscreen colour attachment — plus the depth attachment under it — and the geometry drawn into
it, both owned. Behind the two pointers sit two images and their views, a render pass's worth of
pipeline state, two shader modules and two buffers (vertex plus staging). `target` allocates all of
it, `destroy_target` releases all of it, and a `Target` must be destroyed before the `Renderer`
that made it — the Vulkan objects go first, the host blocks after.

The dimensions are fixed when the target is made. A resize is a new `Target`, not a call.

## Lifecycle

### `headless`

```dux
fn headless(validate: bool) -> Result<Renderer, error.Error>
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

### `wake`

```dux
fn wake(validate: bool, requests: *instance.Requests, presents: Option<instance.Presents>) -> Result<Renderer, error.Error>
```

The windowed twin of `headless`. Everything `headless` does — device selection, the 1.3 floor, the
entry-point tables, the optional validation layer — plus two things a window demands: `requests`
carries the instance extensions the display server names (GLFW's list, via
`xud/platform/glfw.extensions`), and `presents` carries the question *does this physical device
present to this surface*, answered by the platform's `glfwGetPhysicalDevicePresentationSupport`
passthrough. A device that draws but cannot present is skipped, and if none can, the verdict is
`Error::Unsupported("no device shows this window")` rather than a swapchain that would fail later.

The surface itself is not here — it is made by the platform (`glfw.surface`) and handed to `screen`
— because the renderer must exist before a surface can, and `presents` needs the instance to ask
its question with.

### `instance_handle`

```dux
fn instance_handle(renderer: *Renderer) -> rawptr
```

The `VkInstance` behind the renderer, as an opaque pointer — the one argument
`glfw.surface` needs to build a `VkSurfaceKHR` against this instance. It is a handle, not an
object: do not destroy it here, and do not use it after `destroy`.

### `wait_idle`

```dux
fn wait_idle(renderer: *Renderer)
```

`vkDeviceWaitIdle`. Teardown needs it in the caller's hands: frames presented but never re-acquired
still have command buffers in flight, and destroying the geometry they reference while they run is
exactly what the validation layer shouts about. Call it once after the loop ends and before
`destroy_fixture`.

### `drop_surface`

```dux
fn drop_surface(renderer: *Renderer, surface: rawptr)
```

Destroys a surface made by `glfw.surface`. GLFW 3.5 creates surfaces but does not destroy them, so
the instance's entry point lives behind this call. The swapchain made from the surface must already
be gone — `destroy_screen` first, then this, then `destroy`.

### `destroy`

```dux
fn destroy(renderer: *Renderer)
```

Waits for the device, then destroys it and the instance with it, and frees what `headless`
allocated. Not fallible by design: the wait is `vkDeviceWaitIdle`, whose only interesting failure
is a lost device, and a lost device has nothing left to destroy.

Every `Frame` made from this renderer must already be gone. Outstanding frames leak a device
handle's worth of Vulkan objects, which the validation layer will report loudly at teardown.

## Targets

### `target`

```dux
fn target(renderer: *Renderer, width: u32, height: u32) -> Result<Target, error.Error>
```

Makes a colour attachment of `width` × `height` in `B8G8R8A8_UNORM`, optimal tiling, device-local,
usable as a colour attachment and as both ends of a copy, with a view over it — and the geometry
drawn into it. The viewport and scissor are the full size, so the M2 triangle spans the frame.

Two allocations and the Vulkan objects behind them: a caller that asks for a target owes
`destroy_target`, in that order. `Error::Unsupported("no memory type carries the bits this
allocation wants")` is the unusual one and means the device has no memory that is both device-local
and fits the usage; `Error::OutOfDeviceMemory` and `Error::Vk` cover the API saying no more plainly.

### `destroy_target`

```dux
fn destroy_target(renderer: *Renderer, made: *Target)
```

Destroys the pipeline, the layout, the shader modules, the buffers, the view and the image, then
frees the two host records. It does not wait for the device, so the draws that touched this frame
must already have finished — every `draw` returns after its fence has passed, so today that is
automatic. After the call the `Target` names nothing; do not draw with it again.

## Drawing

### `draw`

```dux
fn draw(renderer: *Renderer, made: *Frame) -> Result<(), error.Error>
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
fn pixels(renderer: *Renderer, made: *Frame) -> Result<[]u8, error.Error>
```

Copies the frame into host-visible memory and returns `width * height * 4` bytes, row-major from
the top left, **RGBA**. The image itself is `B8G8R8A8`, so the copy is swizzled on the way out and
the first byte of a pixel is its red. Values are display-encoded — the shader applies the sRGB
curve on the way to the attachment (§6 §6.6), so `255` is full white, not linear 1.0 — and no
un-projecting is done here.

The slice is allocated and belongs to the caller: `free` it when finished, or it is reported by the
leak bookkeeping at exit (§13.4). Reading the same frame twice allocates twice.

### `save_png`

```dux
fn save_png(made: *Frame, path: string, rgba: []u8) -> bool
```

Writes `rgba` to `path` as an 8-bit RGBA PNG, using the frame only for its `width` and `height`.
`rgba` must be at least `width * height * 4` bytes — exactly what `pixels` hands back — and is
taken as-is, already encoded. Answers `false` when the encode or the write failed; it does not
report which, because the only useful response is to look at the path and try again. Nothing here
touches the device, so a picture can be re-saved from bytes alone without a renderer.

## Screens

### `Screen`

```dux
struct Screen {
    inner: *display.Display,
}
```

A swapchain and the in-flight wheel beside it: three cells, each a fence (born signaled), an
acquire semaphore, a present semaphore and a resettable command pool — §8.4's `frames_in_flight`
of 3. Like `Renderer`, an opaque handle; like `Frame`, destroy it before the `Renderer` that made
it, and before the surface it was built on.

### `screen`

```dux
fn screen(renderer: *Renderer, surface: rawptr, width: u32, height: u32, vsync: bool) -> Result<Screen, error.Error>
```

Creates the swapchain for `surface` at `width` × `height` and spins the wheel. The format is
`B8G8R8A8_UNORM` with the sRGB-nonlinear space when offered — the frame's own tone map applies
the sRGB transfer in the shader, so the swapchain is not asked to encode it a second time — and
falls back to `B8G8R8A8_SRGB` on a surface that offers only that. The present mode is the first
of FIFO, FIFO_RELAXED and MAILBOX the surface offers, and `vsync: false` asks for MAILBOX first
instead (§8.4's preference order). Image count is the surface's minimum plus one, clamped to its
maximum.

### `destroy_screen`

```dux
fn destroy_screen(renderer: *Renderer, made: *Screen)
```

Waits for the device, destroys the wheel's semaphores, fences and command pools, then the
swapchain, its images and views. After this the surface can be dropped.

### `resized`

```dux
fn resized(renderer: *Renderer, made: *Screen, width: u32, height: u32) -> bool
```

Asks whether the window's current extent differs from the swapchain's. §8.4 lists extent-change as
one of the recreation triggers; this is the one the window hands you before the frame begins,
so the rebuild happens at the safe point instead of mid-draw.

### `resize`

```dux
fn resize(renderer: *Renderer, made: *Screen, width: u32, height: u32) -> Result<(), error.Error>
```

Rebuilds the swapchain at the new size — the one place recreation happens, per §8.4. It waits for
the device first (resize is the safe point; nothing is in flight), destroys the old chain, and
creates a new one passing the old as `oldSwapchain` so the driver may reuse memory. The wheel
survives: its cells are the swapchain's neighbours, not its parts. Zero-sized extents are refused
with `Error::SurfaceUnavailable` rather than passed to the driver.

## Fixtures

### `Fixture`

```dux
struct Fixture {
    parts: *core.Tri,
}
```

The M2 triangle as a pipeline: shader modules, vertex buffer, push-constant layout. A pipeline
built for dynamic rendering is welded to the *format* it renders into — the
`VkPipelineRenderingCreateInfo` must name it exactly — so a `Fixture` belongs to the attachment it
was built for, and `Frame` and `Screen` need different ones.

### `screen_fixture`

```dux
fn screen_fixture(renderer: *Renderer, made: *Screen) -> Result<Fixture, error.Error>
```

Builds the triangle against the screen's own swapchain format, whatever `screen` picked. Make it
after the `Screen`, destroy it before the `Screen` (and after `wait_idle`, so no in-flight frame
still references it).

### `destroy_fixture`

```dux
fn destroy_fixture(renderer: *Renderer, gear: *Fixture)
```

Destroys the pipeline, layout, shader modules and buffers behind a `Fixture`, headless or screen
alike. As with `destroy_frame`, the draws that used it must have finished.

## The frame loop

A frame on a screen is five calls, in §4.2's order. `Shown` is the frame in flight — the wheel
cell it belongs to, the image acquired from the swapchain and its view, the extent, and the
command buffer being recorded into. It is a record from `show` and an argument to the calls that
follow; it does not outlive the frame.

```dux
see := gfx.show(&renderer, &board)?             // wheel's turn; fence wait; command buffer restarts
gfx.grab(&renderer, &board, &see)?             // acquire the swapchain image
gfx.paint(&renderer, &gear, &see)?             // record: barrier, clear, draw, transition to present
gone := gfx.present(&renderer, &board, &see)   // submit and present; the wheel turns
```

A stale answer from `grab` or `present` (`OutOfDate`, `Suboptimal`, `SurfaceUnavailable`) is
handled, not panicked: `skip` the frame if it has not been submitted, rebuild the screen, keep
looping. `examples/hello_window.dux` is the worked example.

### `show`

```dux
fn show(renderer: *Renderer, made: *Screen) -> Result<display.Shown, error.Error>
```

Begins the frame the way §4.2 orders it: take the wheel's next cell, wait its fence (so at most
three frames are ever in flight), reset the fence, reset and restart its command pool. The image is
*not* acquired yet — that is `grab` — because an acquire that fails with `OutOfDate` must be able
to retire the frame cleanly, and a frame that never acquired has nothing to retire.

### `grab`

```dux
fn grab(renderer: *Renderer, made: *Screen, shown: *display.Shown) -> Result<(), error.Error>
```

`vkAcquireNextImageKHR` on the cell's acquire semaphore, and fills in the image, view and index
`paint` needs. `Error::OutOfDate`, `Error::Suboptimal` and `Error::SurfaceUnavailable` are not
disasters — they are the swapchain saying *rebuild me*: answer with `skip`, then `resize` or let
the loop's next turn handle it, as `hello_window` does. Anything else is a lost device.

### `skip`

```dux
fn skip(renderer: *Renderer, made: *Screen, shown: *display.Shown) -> Result<(), error.Error>
```

Retires a frame that will never be presented: end the command buffer, submit it with no waits and
no signals — so the cell's fence still passes and the wheel can turn — and present nothing. The
acquire semaphore that was signalled and never waited on is retired by the submit's implicit
queue progression; this is the one place a cell is spent without painting it.

### `paint`

```dux
fn paint(renderer: *Renderer, gear: *Fixture, shown: *display.Shown) -> Result<(), error.Error>
```

Records into the frame's command buffer: the transition into colour-attachment-optimal, the clear,
the draw, and the transition into `PRESENT_SRC_KHR` that lets the image be presented. Recording
only — nothing submits or waits here, so the frame stays in flight until `present`.

### `present`

```dux
fn present(renderer: *Renderer, made: *Screen, shown: *display.Shown) -> Result<(), error.Error>
```

Submits the command buffer waiting on the acquire semaphore, signalling the cell's present
semaphore and fence, then presents the image waiting on that semaphore, and turns the wheel.
`OutOfDate` and friends arrive here as they do at `grab`: the frame was already submitted, so the
answer is to rebuild the screen and keep going, not to retry the submit.

One caveat §8.5 knows about: three per-frame present semaphores are correct when the presentation
engine keeps up, and a compositor that falls more than three images behind reuses a semaphore the
swapchain may still hold — the validation layer will say so loudly. The fixes the layer suggests
(per-image semaphores, or `VK_KHR_swapchain_maintenance1` with a fence on present) are candidates
for a later milestone; on a box where presents complete, presents complete.

## Diagnostics

### `validation_messages`

```dux
fn validation_messages(renderer: *Renderer) -> u32
```

How many times the validation messenger has spoken since the process started (§8.15). Every render
case ends with `assert(gfx.validation_messages(&renderer) == 0)`: warnings count, and a case that
draws a correct picture *and* earns a complaint is a case that will break when the layer tightens.

Two honest wrinkles. The counter is process-wide, not per renderer, so with two renderers open it
is the sum of both — this is why the argument is ignored, and why the number is read once, at the
end, from a case that opened one renderer. It never resets; a program that wants a delta reads it
twice and subtracts.

## Not yet

Depth, MSAA, real materials and the draw list are M4 and M5. Until then `draw` and `paint` draw
one triangle and `Frame`/`Screen` are the closest things to a pass that exist.

The recreation triggers §8.4 lists are half wired: extent-change arrives through `resized`, and
`OutOfDate`/`Suboptimal`/`SurfaceUnavailable` arrive through `grab` and `present`, but a *lost*
surface (window destroyed, monitor unplugged) still needs the platform to say so before
`recreate` can do the deeper rebuild. The example treats every stale answer as a resize.

One rough edge a caller meets immediately: the `error.Error` these signatures name lives in
`src/vk/error`, below the `xud/` line (§5), because door 1 has no error module of its own yet. A
game that wants to `match` a failure rather than `panic` on it has to import past the boundary for
now; §17 raises where that type should live.

## Rungs for the engine itself

These five exist so `xud/game` and `xud/shapes` can be written against this module and
nothing below it (door 1 stands only on door 2's floor). A game should not need them; a
second engine-level library is their intended reader.

### `engine`

```dux
fn engine(renderer: *Renderer) -> *core.Gfx
```

The device handle in the clear: the same `core.Gfx` this `Renderer` wraps, for engine-level
code that builds its own pipelines and buffers through `core` and `alloc`. Nothing here
secretly frees what you hand it; teardown order stays yours.

### `screen_format`

```dux
fn screen_format(made: *Screen) -> c_uint
```

The swapchain's chosen `VkFormat`, the number every pipeline that draws into this screen
must be built against. A pipeline is welded to its format, so an engine-level draw list
asks this question once, at the same moment it builds its first pipeline.

### `screen_samples`

```dux
fn screen_samples(made: *Screen) -> c_uint
```

The `VkSampleCountFlags` the screen renders with: the highest of 4x, 2x, 1x that the
physical device answers yes to for the swapchain's format. Pipelines that draw into this
screen must be built with the same count — `screen_fixture` and the shape kit both ask, so
only an engine with its own pipelines needs to.

### `frame_of`

```dux
fn frame_of(see: *display.Shown) -> u32
```

Which of the three in-flight cells this frame owns, 0 to 2. Anything that keeps per-frame
state — a vertex arena, a descriptor set, a uniform ring — indexes it with this number, so
the state a frame touches matches the fences the wheel already waits on.

### `no_pass`

```dux
fn no_pass() -> Pass
```

The empty `Pass`: no device, no image, harmless to hold. A game loop that keeps a `Pass` in its
state starts from this one, the way a slice starts from `makes(T, 0)`.

### `begin_pass`

```dux
fn begin_pass(renderer: *Renderer, see: *display.Shown, tone: math.Color) -> Pass
```

Opens the frame's render pass without drawing anything: colour and depth are transitioned and
cleared — colour to `tone`, depth to 1.0 — and the viewport is set to the image's extent. What
follows belongs to this pass and must end with `end` before anything else opens one.

### `Pass`

```dux
struct Pass { ... }
```

The open render pass, in the hand: the image it clears, the command buffer it records into, and
the frame slot that owns both. `begin_pass` makes one; its three verbs are below. Nothing
else may write the frame's command buffer while a `Pass` is open.

### `spare`

```dux
fn spare(self: *Pass) -> rawptr
```

The frame's second command buffer — recorded alongside the pass and submitted *before* it. This
is the only legal place for a frame's `vkCmdCopyBuffer` and its barriers (copies inside a render
pass instance are forbidden), so a draw list stages its arena here and the GPU has the bytes by
the time the pass binds the buffer.

### `extent`

```dux
fn extent(self: *Pass) -> (u32, u32)
```

The pass's width and height in pixels — the extent of the image acquired for this frame, which
during a resize is not necessarily the window's.

### `end`

```dux
fn end(self: *Pass)
```

Closes the render pass and transitions the image to present-ready. The pass is spent after this;
`begin_pass` names the next one.

## Buffers

### `Buffer`

```dux
struct Buffer { ... }
```

A device buffer and its memory, owned, sized at birth. `buffer` makes one the GPU reads (device
local, usable as vertex, index, uniform, indirect and both ends of a copy); `host_buffer` makes
one the CPU writes (host-visible, mapped for its whole life, transfer-src). `data` answers where
the bytes live; `size` answers how many.

### `buffer`

```dux
fn buffer(renderer: *Renderer, bytes: u64) -> Result<Buffer, error.Error>
```

Device-local storage of `bytes` with the general-purpose usage bits set — the buffer a draw list
binds, the upload target of a `host_buffer` copy. Errors are the allocator's: no fitting memory
type, or the device saying no more plainly.

### `host_buffer`

```dux
fn host_buffer(renderer: *Renderer, bytes: u64) -> Result<Buffer, error.Error>
```

Host-visible, host-coherent storage, mapped at creation and unmapped only by `destroy_buffer`.
Write `data` freely until you submit a copy from it; after submit, do not touch those bytes
until the fence says the copy is done.

### `destroy_buffer`

```dux
fn destroy_buffer(renderer: *Renderer, made: *Buffer)
```

Unmaps (if mapped), destroys, frees. It does not wait — the submissions that touch this buffer
must have finished.

### `size`

```dux
fn size(self: *Buffer) -> u64
```

The byte length the buffer was made with. Copies take it on faith: nothing shrinks a buffer.

### `data`

```dux
fn data(self: *Buffer) -> rawptr
```

The mapped start of a `host_buffer`, or `0` for a device-local `buffer` — which is the honest
answer for memory the CPU was never given.

## Screenshots

### `stare`

```dux
fn stare(renderer: *Renderer, see: *display.Shown) -> Result<core.Shot, error.Error>
```

Records the screenshot of one already-recorded frame into that frame's own command buffer:
a layout transition to transfer-src, a copy of the image into a fresh staging buffer, and
the transition back to present. Call it after the pass has ended and before the frame is
presented — the copy must sit between the frame's last write and its present, because a
presentable image may not be touched once it has been presented. The answer is a `Shot`;
nothing has been read yet.

### `sight`

```dux
fn sight(renderer: *Renderer, taken: *core.Shot) -> Result<[]u8, error.Error>
```

Waits for the device, maps the staging buffer of a `stare`, and answers the frame's
pixels as RGBA — blue and red flipped out of Vulkan's order — freeing the staging buffer
on the way out. Call it after the present that carried the frame.

### `stamp`

```dux
fn stamp(path: string, wide: u32, high: u32, rgba: []u8) -> bool
```

Writes pixels out as a PNG through stb_image_write. True when the file was written.
`xud/game` uses these three to honour `XUD_SHOT`: the last frame of a bounded run is
stared at, sighted after its present, and stamped to the named file.

### `Shot`

The handle on a screenshot in flight: the staging buffer a `stare` copied the frame into,
still unmapped. A value; two names for one `Shot` are the same capture.

### `discard`

```dux
fn discard(renderer: *Renderer, taken: *Shot)
```

Frees a `Shot`'s staging buffer without reading it. A frame that armed a shot and then
never presented — the acquire was OutOfDate, the loop started again — must discard before
it arms the next one, or the abandoned staging buffer is a leak the device reports at
teardown.
