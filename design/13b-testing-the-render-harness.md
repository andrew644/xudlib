# xudlib design · §13 Testing: the headless render harness, the leak gate, examples as tests

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§13.3 – §13.5**.

### 13.3 Ring 3 — the headless render harness (how a frame gets proven)

`tests/render/harness.dux` opens a device with **no window and no surface**, creates an offscreen
target, runs a scene, submits, waits, and reads back. This is the same code path a shipped frame
takes, minus the swapchain, which is exactly why it is worth having: it is the reason "no display
server on this box" (§3) has never once blocked a milestone.

```
tests/render/case_triangle.dux    → 64×64, clear + one draw; assert the centre pixel is the
                                     expected colour and a corner pixel is the clear colour
tests/render/case_cull.dux        → two boxes, camera aimed at one; assert draws==1 in stats()
tests/render/case_shadow.dux      → a lit cube on a plane; assert the shadowed region is darker
                                     than the lit region by a margin, not a golden equality
tests/render/case_text.dux        → "ABC" at 32 px; assert the ink coverage is in a range
```

Golden images exist but are used loosely: `stb_image_write` dumps a PNG, and the diff is
"per-channel mean absolute error < ε" rather than byte equality, because a Mesa upgrade changes
filtering and a byte-diff golden becomes a maintenance chore that teaches people to regenerate
them without looking. Assertions on *statistic* (mean luminance in a region, pixel counts, a
depth-range check) are the durable form and they are the default.

Three rules: validation layers on for every render case, with the stderr grepped for
`Validation` and a hit being a failure (§8.15); no test leaves a handle alive, checked at
`close()`; and every case prints its own `key=value` stats so a failure in CI says what the frame
did, not only that it differed.

### 13.4 The leak gate

`duxc test` already reports leaks in its verdict. xudlib adds the layer above: each handle table
and each allocator block reports live counts at teardown, and `tests/leak_gate.dux` asserts the
whole set is zero after a load/play/unload cycle. This is the test that keeps §4.5's tables honest
and it is the one that fails loudest during development, which is the point.

### 13.5 Examples as tests, and tests as documentation

Each example ported from xudlibc (§9.4 — the running tally and each verdict live in
[`examples/README.md`](../examples/README.md)) has a `--headless` flag added by the harness:
it renders one frame to `out/<name>.png`, prints the stats line, and exits 0. That makes the
example list also be the smoke-test list, and it means a PR that breaks text rendering breaks
`examples/hello_font.dux --headless`, which is a reviewable failure. The interactive path (a real
window) is exercised by a human; `ADMIN.md` asks for a session so that this is possible, and until
it exists the headless path is the one that carries the design.

---

