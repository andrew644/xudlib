# `xud/input` — the state of the keyboard and mouse

**Door 1's published input as of M3.** There are no events here (§7): callbacks write into a
table, and the table is read — held or edge — once per frame, after the platform has been pumped
and settled. A game asks *is the key down*, never *did a key event arrive*.

A program imports one module:

```dux
import xud.input
```

The table is filled by GLFW's callbacks (`xud/platform`) and cleared by `glfw.settle()` at the end
of each frame's input handling: edges report what happened *during the frame just pumped*, held
reflects the settled truth. Reading `tapped` twice in one frame gives the same answer; reading it
after `settle` gives `false`.

The `usize` every key call wants is GLFW's own code; the constants below name the ones a game
reaches for without looking anything up. The full GLFW table (letters, F-keys, numpad) works at
these calls unchanged, since nothing here translates codes, only bounds-checks them. Mouse
buttons share the reads, in their own table of eight.

## Keys

### `down`

```dux
fn down(key: usize) -> bool
```

Is the key held, as of the last `settle`. True for every frame it stays pressed; a key code past
the table reads as up.

### `tapped`

```dux
fn tapped(key: usize) -> bool
```

Did the key go down during the frame just pumped. True exactly once per press, even under key
repeat — a held key repeats its *held* state, not the edge.

### `lifted`

```dux
fn lifted(key: usize) -> bool
```

Did the key come up during the frame just pumped.

### `ESCAPE`

```dux
const ESCAPE: usize = 256
```

The key every pause menu and every frame-capped example watches.

### `ENTER`

```dux
const ENTER: usize = 257
```

Main enter, not the numpad's — GLFW keeps those apart, at 335.

### `TAB`

```dux
const TAB: usize = 258
```

Inventory cycles love it; the code is GLFW's, the use is yours.

### `SPACE`

```dux
const SPACE: usize = 32
```

The jump key, and GLFW's own number for it.

### `LEFT_SHIFT`

```dux
const LEFT_SHIFT: usize = 340
```

Left of the two shifts; the right one is GLFW 344 and unlisted, same table.

### `LEFT_CONTROL`

```dux
const LEFT_CONTROL: usize = 341
```

Left of the two controls; the right one is GLFW 345 and unlisted, same table.

### `UP`

```dux
const UP: usize = 265
```

Arrow up, one of the four in the table below.

### `DOWN`

```dux
const DOWN: usize = 264
```

Arrow down, one of the four arrows the table names; WASD is yours to add.

### `LEFT`

```dux
const LEFT: usize = 263
```

Arrow left; the mouse takes the other left, through `LEFT_BUTTON`.

### `RIGHT`

```dux
const RIGHT: usize = 262
```

Arrow right, GLFW's 262, read with `down` like every other key.

## Mouse

### `held`

```dux
fn held(button: usize) -> bool
```

Is the mouse button down, as of the last `settle`.

### `clicked`

```dux
fn clicked(button: usize) -> bool
```

Did the mouse button go down during the frame just pumped. A release is the raw edge table's
until door 1 grows a mouse twin of `lifted`.

### `cursor_x`

```dux
fn cursor_x() -> f64
```

The cursor's last known horizontal position in window coordinates. Updated whenever the window
gets a cursor event; a window that never received one says `0`.

### `cursor_y`

```dux
fn cursor_y() -> f64
```

The vertical half of `cursor_x`, same window coordinates and same last-known rules.

### `scrolled_x`

```dux
fn scrolled_x() -> f64
```

How far the wheel turned sideways during the frame just pumped, in GLFW's scroll ticks (typically
±1 per notch, fractional on precision trackpads). Zero after `settle`; accumulated if several
scroll events landed in one frame.

### `scrolled_y`

```dux
fn scrolled_y() -> f64
```

The vertical wheel, same rules as `scrolled_x`.

### `LEFT_BUTTON`

```dux
const LEFT_BUTTON: usize = 0
```

The button everything defaults to — GLFW's button zero.

### `RIGHT_BUTTON`

```dux
const RIGHT_BUTTON: usize = 1
```

The secondary button, GLFW's one — context menus live here.

### `MIDDLE_BUTTON`

```dux
const MIDDLE_BUTTON: usize = 2
```

The wheel, when it presses.

Buttons past the eighth are out of the table and read as up, at every call.

## Not yet

Text input (IME, character callbacks) and gamepads are §7's and arrive with the milestone that
needs them. Where the key *names* should live — these constants or a proper door-1 enum — is
raised in §17; the GLFW numbers are the floor, not the plan.
