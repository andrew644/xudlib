# xudlib design · §9 Assets: cache, tools, files and time

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§9.3 – §9.5**.

### 9.3 The asset cache

```
load(path) → cache.lookup(path) → hit: return the handle
                                 → miss: read bytes → decode → upload → insert → return
```

Keys are the path *as given*, normalised, plus a content hash used only for the debug "the file
changed under us" warning — a game that overwrites an asset on disk gets a log line, not a
surprise re-upload. The cache owns the `MeshHandle`/`TexHandle` it created and frees them at
`g.close()`, in reverse creation order (a material referencing a texture is freed before the
texture). Reload-on-change is a debug-build `g.reload_assets()`, never automatic.

Where the bytes come from is one function, `read_file(path) -> Result<[]u8, Error>` (§9.5). Every
loader goes through it, so a future zip/pak filesystem is one function and not a refactor. There is
no async loading in v1: a load between frames is fine, a load during a frame shows up in the
overlay, and §14 says what to do about it.

### 9.4 Tools, later, and what they will not be

`todo.md` says tools may come later; this document's position is that they stay CLI and stay out of
the game's build:

| Tool | Does | Never does |
|---|---|---|
| `xud-cook` | `.glb`/`.png` → the cooked form (§9.1 later), mip-chain and BC encode, the shader table (§8.11) | become required to build a game |
| `xud-import` | FBX/OBJ → `.glb`, by shelling out to `assimp`/`blender` if installed | own a format |
| `xud-shaders` | `.glsl` → `.spv` + `spirv-val` + the generated table | compile at run time |
| `xud-inspect` | print a `.glb`/texture/sound, print the pipeline cache contents | render anything |

The reason to insist on "never required": the anchor sample in §1 has no build step beyond
`duxc build`. A game must be cloneable and runnable without a converter.

### 9.5 Files, bytes, and time

Dux ships no `std/fs`, no `std/time`, no `std/threads` today (§15 L-8), and M0 adds the first two.
So `xud/fs` is a thin façade — `fs.read_file(path) -> Result<[]u8, Error>`, `fs.write_file`,
`fs.exists`, `fs.join`, `fs.exe_dir` — implemented on `std/fs` once M0 lands and on C stdio until
then. Keeping that seam inside xudlib costs ten lines and buys two things: the fallback below
already works and is proven on this box, and a game never learns which implementation it got.

The stdio version that compiles and runs today (`read 382 bytes first=35`), with the places a C
programmer gets surprised marked:

```dux
#[c_include("stdio.h")]
mod cs;

fn read_file(path: string) -> Result<[]u8, Error> {
    if Some(h) := cs.fopen(path, c"rb") {       // `string` -> `*c_char` is free; C's NULL is None
        cs.fseek(h, 0, 2)                       // SEEK_END
        n := cs.ftell(h) as u64                 // c_long -> u64 is a written `as`
        cs.fseek(h, 0, 0)
        buf := makes(u8, n)                     // []u8, zero-initialised, context allocator
        p := &buf[0]                            // bind first: `&buf[0] as rawptr` parses as
        got := cs.fread(p as rawptr, 1, n, h)   //   &(buf[0] as rawptr) — L-9
        closed := cs.fclose(h)
        if got != n || closed != 0 { return Err(Error::Malformed(path)) }
        return Ok(buf[0..n])
    }
    return Err(Error::NotFound(path))
}
```

Three facts that are not obvious and are paid for in probes: a `match` in `return` position needs
its arms to agree, and a `return Ok(..)` inside a block arm makes that arm a `()`, which is why the
shape is `if Some(h) :=` plus trailing returns rather than `return match`; the pointer handed to
`fread` has to be bound to a name before it is cast (§15 L-9); and the buffer this returns is the
caller's to `free` — forgetting produced the leak report (`leaked 382 bytes, allocated at rf3.dux:11`)
that §13.4 is built on.

Rules that come from having lived with this: one `fopen` per file, always closed on every path
including the error path (a leaked `FILE` is a leaked descriptor, and the leak report does not catch
it); `ftell` before `fseek(0, SEEK_SET)` or the value is meaningless; `size_t` is `u64` here and is
written as such; text is UTF-8 bytes and nothing pretends otherwise. `write_file` is the same nine
lines with `c"wb"`, and it is what the screenshot/golden path (§13.3) and the pipeline-cache blob
(§8.8) use.

`string ↔ *c_char` also goes through `std/c` (`to_string`, `to_string_lossy`) when a C call hands
back a `char *`; the `std` the compiler carries answers that import, and `DUX_STDLIB`, when
anyone sets it, only names a root tried first (§3).

---

