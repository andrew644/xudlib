# xudlib design · §4 Door 1 — the game API: errors and handles

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§4.4 – §4.5**.

### 4.4 Errors

`?` exists and works (`v := inner()?` compiles and runs), but it cannot change the error type —
`?` handing back `A` inside a function returning `Result<_, B>` is `E0201` (§15 L-11) — so every
boundary between subsystems propagates with a written `match`. xudlib does not fight that; it keeps
the error type small and the common path short.

```dux
enum Error {
    Vk(vk.VkResult, string),      // a call failed; the string names the call
    Unsupported(string),          // the device/extension/feature is absent — a verdict, not a bug
    OutOfMemory,                  // host allocation
    OutOfDeviceMemory,            // VkResult OUT_OF_DEVICE_MEMORY / OUT_OF_POOL_MEMORY
    DeviceLost,                   // the device is gone: the only recoverable action is to restart
    SurfaceUnavailable,           // no display, no window, no visible format
    NotFound(string),             // an asset path named nothing
    Malformed(string),            // a file that exists is not a document we can read
    OutOfHandles,                 // a slot table is full — raise its cap or free something
    Internal(string),             // an invariant broke: report it, then close
}

fn device_idle(d: *Gfx) -> Result<(), Error> {
    return check(vk.vkDeviceWaitIdle(d.device), "vkDeviceWaitIdle")
}

fn check(r: vk.VkResult, what: string) -> Result<(), Error> {
    if r == 0 { return Ok(()) }
    if r == -4 { return Err(Error::DeviceLost) }
    return Err(Error::Vk(r, what))
}
```

Rules: a fallible function returns `Result` and nothing else; a `Result` that is dropped is a
warning the engine's own build turns into an error (`-D unused-result`); `panic` is reserved for
"the engine's own invariant broke", never for a missing file or an absent extension; the only
place an error becomes a `println` is inside the `xud/log` rung, so a game controls what its
player sees.

### 4.5 Handles and their caps

A handle is `{ index: u32, generation: u16, kind: u8 }` — 8 bytes, copyable, comparable, and
use-after-free is a generation mismatch that a debug build traps at instead of drawing garbage.
Handles are per-`Gfx` (an index from one device is meaningless in another, and the debug build
says so).

| Handle | Table capacity (v1) | Notes |
|---|---|---|
| `MeshHandle` | 16 384 | vertex+index pair, plus a GPU-side byte range |
| `TexHandle` | 4 096 | the descriptor array's width is frozen into the pipeline layout (§8.9) |
| `MatHandle` | 1 024 | a pipeline key + its uniform/push layout |
| `TargetHandle` | 256 | offscreen color+depth, for the post chain and render-to-texture |
| `PassHandle` | 64 | a recorded render pass in the frame graph (§8.12) |
| `BufHandle` | 8 192 | raw buffers for the door-2 user |
| `SndHandle` | 512 | audio, when it lands (§12) |

Every table has a `stats()` line in the overlay, and every `_test.dux` that leaks a slot makes
the leak report fail (§13.4).

---

