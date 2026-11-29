# xudlib design · §8 Door 2: instance, swapchain, frame, dynamic rendering

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§8.3 – §8.6**.

### 8.3 Instance, device, queues

- Instance: api version 1.3, app/engine name from `game.Desc`, layers = "every validation layer
  the loader advertises" in debug (`VK_INSTANCE_LAYERS` respected, never a hardcoded name — the
  xudlibc rule), no layers in release.
- Adapter selection: prefer `PHYSICAL_DEVICE_TYPE_DISCRETE_GPU`, require `VK_KHR_swapchain`,
  require the maintenance/sync2/dynamic-rendering feature bits, require `samplerAnisotropy`,
  `fillModeNonSolid` (for `wireframe = true` debugging) and `independentBlend`. Selection is a
  pure function over a `Caps` record so a unit test can pin the ordering
  (§13.2) without a device. `g.set_adapter(index)` overrides; the overlay always prints the name.
- Queues: one graphics+present family, one transfer family if it exists (otherwise the graphics
  queue with external flags), one compute family if it exists (needed for §8.9's cluster build;
  its absence is a graceful `Unsupported`, not a startup failure).

### 8.4 Swapchain

`VK_IMAGE_USAGE_COLOR_ATTACHMENT_BIT | VK_IMAGE_USAGE_TRANSFER_SRC_BIT` — the operator is in the
language now (§15 L-1, delivered 2026-11-29), so this is one expression and not a shim.
Chosen format preferring `B8G8R8A8_UNORM` + `SRGB_NONLINEAR` (the engine renders HDR to its own target
and tonemaps into the swapchain image in linear, so the swapchain colour space is `SRGB`),
present mode preference `FIFO` → `FIFO_RELAXED` → `MAILBOX` (`vsync: false` asks for mailbox).
`frames_in_flight = 3`. Recreation on `OUT_OF_DATE`/`SUBOPTIMAL`/extent-change/`VK_ERROR_FULL_SCREEN_EXCLUSIVE_LOST`, in exactly one place, `swapchain.recreate()`, which re-wraps the
images and re-creates the depth buffer and leaves every other resource alone — the only reason a
resize is safe.

### 8.5 Frame structure and synchronisation

Three frames in flight; per-frame: a command pool (reset per frame, `VK_COMMAND_POOL_CREATE_RESET_COMMAND_BUFFER_BIT`), one primary command buffer, one `imageAvailable` semaphore, one
`renderFinished` semaphore, one fence. Acquire waits the fence first, so at most one acquire is
ever outstanding per image. Present-wait (where supported) replaces the fence wait for the
"read this frame's target back" path, which is what the test harness uses to stay cheap.

Ownership rules, stated because barrier bugs are the expensive kind:

- Every resource records its current `VkImageLayout` and its owning queue family at creation, and
  the barrier helper takes `(resource, to_stage, to_access, to_layout, to_queue)` — never a
  hand-written pair of stage masks.
- Layout transitions happen **inside** a subpass where the API permits (the attachment's
  `initialLayout`/`finalLayout`), and between passes through `vkCmdPipelineBarrier2`. A unit test
  asserts the engine never records the same transition twice in a frame.
- Queue transfers: staging → upload queue → graphics, only for assets loaded at runtime; a
  transfer that starts on the wrong family is a debug-build trap.

### 8.6 Dynamic rendering, not render passes

The engine never creates a `VkRenderPass` or a `VkFramebuffer`. Every pass is a
`vkCmdBeginRendering`/`vkCmdEndRendering` pair over `VkRenderingAttachmentInfo`s — up to 8 colour
attachments, resolve via `VkRenderingAttachmentInfo.resolveAttachment`, depth+stencil as one.
Reasons: no render-pass-object explosion when the post chain grows, no framebuffer recreation on
resize, `VK_SUBPASS_EXTERNAL` disappears, and the whole "what are my attachments today" question
is answered by reading the frame graph instead of by grep. This is the single biggest reason the
backend can be small.

`VkRenderingAttachmentInfo.clearValue` is a union, and under R2 the importer grows them in M0 (§15
L-2) so the attachment builders are ordinary Dux. There is deliberately **no C shim here**: an
earlier draft of this document carried a `src/vk/render_shim.h` to bridge the missing union, and it
is deleted rather than deferred, because a bridge that survives into M4 is how a thin Vulkan layer
becomes a C engine with a Dux skin. If L-2 slips, the honest consequence is that M2 waits.

