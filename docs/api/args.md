# `xud/args` — the command line, read back

**M9's small door (§13.5).** `duxc` hands `main` no arguments — the language item takes
none — so an example that wants a `--headless` flag asks the operating system instead:
`/proc/self/cmdline` holds the words the program was started with, NUL-separated, and this
module reads them with `read(2)` (the file claims a size of none, so the ordinary slurp
would read nothing).

```dux
if args.asked("--headless") {
    // one hidden frame, one PNG, exit 0
}
```

`xud/game` asks this question itself: `--headless` hides the window and limits the run to
one frame (or to `XUD_FRAMES` if that is set), which is §13.5's promise that every example
is also a smoke test.

### `asked`

```dux
fn asked(flag: string) -> bool
```

Whether one exact word of the command line equals `flag`. Comparison is whole-word: a
word matches only if it is the flag entire, not a longer word that starts with it. A
program with no readable command line answers false.

## The harness questions

### `hidden`

```dux
fn hidden() -> bool
```

Whether the program should run without a window: the `XUD_HIDDEN` environment variable
set to anything, or a `--headless` word on the command line. Every example passes this
to `glfw.reach` as the "decorated window" answer.

### `limit`

```dux
fn limit() -> u64
```

How many frames to run before closing: `XUD_FRAMES` when that is set, one for a bare
`--headless` run, and none (zero — run until closed) otherwise.

### `shot`

```dux
fn shot() -> string
```

The path `XUD_SHOT` names for the screenshot of the last frame, or the empty string.

### `shot_name`

```dux
fn shot_name(path: string, fallback: string) -> string
```

The path to save under: `path` when one was set; `fallback` when the run is `--headless`
and no path was set — every example passes its own `out/<name>.png`; and the empty
string for an interactive run that asked for no shot.

## The words themselves

### `count`

```dux
fn count() -> usize
```

How many words the program was started with, its own name first. `xud-inspect` reads its
files this way.

### `word`

```dux
fn word(at: usize) -> string
```

The `at`-th word of the command line, counted from 0 (the program's own name). The answer
is a fresh copy the caller owns: `free` it when done, or the leak gate will name you.
