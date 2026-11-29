# xudlib design · §7 Platform layer

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§7**.

## 7. Platform layer

`src/platform` is the only code that knows what a window is.

| Concern | v1 answer | Why |
|---|---|---|
| Window + surface | **GLFW 3.4** via `#[c_include("GLFW/glfw3.h")] #[c_pkgconfig("glfw3")]` (verified working from Dux), using `glfwCreateWindowSurface` | it is installed, it is small, it gives the surface for free, and it is the same choice xudlibc made |
| Headless | a platform backend with **no window and no surface**: `vkCreateInstance` + an offscreen target only | this is what the test harness uses (§13.3); a laptop with no display server must run the whole suite |
| Polling | `poll_events` once per frame, from the engine | GLFW's callback API needs function pointers, which do not cross (§15 L-3). Polling is also what an engine does anyway |
| Input | `xud/input`: key/mouse/gamepad states as `Pressed / Held / Released / Repeat`, axis pairs, dead-zone config | states, not events: a frame-skipping game cannot afford to miss an edge |
| Time | `clock_gettime(CLOCK_MONOTONIC)` through cinterop today, `std/time` after M0; `frame_time()` capped at 0.25 s | no `std/time` exists yet (§15 L-8); a tabbed-out game must not teleport physics, and a monotonic clock must not be a wall clock |
| Clipboard, cursor, icon, DPI | GLFW calls, door 1 | DPI-aware extents (framebuffer size, not window size) drive the swapchain extent |
| Wayland / X11 | whatever GLFW picks | `[Q-09]` — raw Wayland later, if a game needs something GLFW will not expose |

The seam: `platform.Backend` is a record of plain functions (`#[no_context]`, C-ABI-clean), and
`xud/gfx` only ever receives a `VkSurfaceKHR` plus an extent and a "does this device present on
this queue" question. Dropping GLFW for SDL3 (present on this box) is then a new file, and
`VK_EXT_headless_surface` is a third.

---

