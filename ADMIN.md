# Admin requests

Things I cannot do myself, in the order they would unblock work. `DESIGN.md` §3 records how each
one was measured; the milestone it gates is named in every entry.

## 1. Put the current `duxc` on `PATH`

`~/bin/duxc` is a stale M5-era build: it has no `test`, `fmt`, `cimports` or `lsp` subcommands, so
anything that runs `duxc` from `PATH` silently uses a compiler that cannot run this repo's test gate
(`DESIGN.md` §13.1). The working build is `~/repos/duxlang/target/debug/duxc` (M8, `dux 0.1.0
(LLVM 23.1, inkwell feature llvm23-1)`), and everything in the design doc was measured with it.

Please replace the `PATH` entry with a build of current HEAD, e.g.

```
cd ~/repos/duxlang && cargo build --release && ln -sf ~/repos/duxlang/target/release/duxc ~/bin/duxc
```

Gates: everything, and **more than before** — R2 makes M0 work in `~/repos/duxlang`, so the compiler
I rebuild and re-run all day is the one that must be current on `PATH`, not just convenient.
Until then every command in this repo must be written with the long path.

## 2. Set `DUX_STDLIB` in the dev shell profile

`DUX_STDLIB` must name **the tree that holds `std/`**, not `std/` itself:

```
export DUX_STDLIB=$HOME/repos/duxlang
```

`…/duxlang/std` produces `the standard library does not ship std/c in this build yet — looked for it
at std/c.dux`, which reads like a missing feature rather than a wrong path. Gates: any program that
imports `std/c` or `std/mem`, i.e. §9.5 and therefore M1.

## 3. ~~Install the single-header C libraries~~ — closed, nothing to do

Ruled on 2026-11-28: `cgltf` and `miniaudio` are **vendored** under `src/native/` with their licence
headers (R3, `DESIGN.md` §9.1). No packages are needed for them, and `volk` / `vk_mem_alloc.h` are
not wanted at all — VMA is C++ and volk is exactly the layer §8.2 implements in Dux once M0 lands
the function-pointer item.

Still installed and used as-is, no action needed: `stb_image.h`, `stb_image_write.h`,
`stb_truetype.h`, `vulkan/vulkan.h`, `GLFW/glfw3.h`.

## 4. Give me a graphical session, or accept headless-only verification

`DISPLAY` and `WAYLAND_DISPLAY` are unset and `XDG_SESSION_TYPE=tty`, so no windowed example can be
run here. There is no `Xvfb` installed either. This blocks human verification of M2 and every
interactive example after it — `DESIGN.md` §13.5 makes the headless path carry the automated proof,
but "the window opens and the cube spins" still needs eyes somewhere.

Any one of these is enough: a Wayland/X11 session I can be pointed at, `dnf install xorg-x11-server-Xvfb`
so `xvfb-run` can host GLFW's X11 backend, or an explicit instruction that windowed examples are
verified by you rather than by me. Gates: M3 and every interactive example after it.

## 5. A real GPU, when there is one to have

The only Vulkan device here is `llvmpipe (LLVM 23.1.5, 256 bits)` — a CPU device. It is a fine
correctness target (headless frames, validation, the §13.3 render tests all work on it today) and a
useless performance target: nothing in `DESIGN.md` §14 can be measured against it, and driver-specific
behaviour (MSAA resolve, format support, present modes) is untested. Requesting a machine or a
discrete GPU I can run the examples on before M5's budget review.

## 6. Optional tooling, nice to have and not blocking

Not blocking, recorded so `DESIGN.md` §3's tool table is auditable and so nobody re-checks:

| Item | Status | Wanted? |
|---|---|---|
| `glslangValidator -V`, `spirv-val` | installed, both used by §8.11 | no action |
| `glslc` | absent | nice to have; `glslangValidator` is what the build script calls |
| `spirv-cross` | absent | only for reading someone else's SPIR-V while debugging |
| `dxc` | absent | only if HLSL ever becomes an input |
| `vulkan-tools` (`vulkaninfo`) | installed and working | no action |
| `VK_LAYER_KHRONOS_validation` at `/usr/share/vulkan/explicit_layer.d/VkLayer_khronos_validation.json` | installed | no action, and §8.15 depends on it |

## 7. Session length: this work keeps hitting the 200k window

Three interruptions in two days, all the same cause — `DESIGN.md` is 112 KB and I read and rewrite
large spans of it:

| Log evidence | What happened |
|---|---|
| `23:52:17 · response truncated at max_tokens` → `23:55:07 · compacted 218 messages (~165231 → ~23309)` → `! model API returned 400: … Failed to parse tool call arguments as JSON` | one 34 KB `write` of `DESIGN.md` ran past `max_tokens: 16384`, so the tool call entered the history as half-written JSON and every later request was rejected by the chat template |
| `2026-11-29 02:05:39 · response truncated at max_tokens` → `02:06:53 · compacted 47 messages` | same shape, recovered |
| `2026-11-29 03:53:16 · context overflow` → `03:58:52 · compacted 322 messages (~160229 → ~23425)` | 160k tokens against a 200k window, spent re-reading the document to verify it |
| the third one, ~04:06 | no `!` line at all — the request was refused before any response came back, so nothing was logged |

What I can do and will: read by line range instead of whole-file, patch with targeted edits instead
of rewriting the document, and commit every step — which is why none of these crashes lost work.

What would help from you, if it is easy: a larger `max_model_len` on the inference server (it
reports 200000 today), or a larger `max_tokens` in `~/.config/rho/config.yaml` (16384 today) so a
long file-writing turn cannot be cut mid-JSON. Neither is required — the work is committed and the
sessions restart — but M0 touches many files in `~/repos/duxlang` and I would rather not spend three
compactions doing it. Gates: nothing; it costs restarts and compactions rather than correctness.

## 8. Confirm which duxlang history is the one to build on

`DESIGN.md` §0 says duxlang is at M7, and `ADMIN.md` §1 says the working build is M8. The checkout I
was told to work in is neither:

| Measured 2026-11-29 in `~/repos/duxlang` | Result |
|---|---|
| `git log --oneline -3` | `12a4c54 Remove done ADMIN items` → `8ef4e52 The window opens: raylib verified…` → `7d72113 Speak to the editor: duxc lsp`; `origin/main` is `12a4c54` |
| `duxc --version` | `dux 0.1.0 (LLVM 23.1, inkwell feature llvm23-1)` — the same version string §0 quotes for M7 |
| the M7 commit §0 names | `8ef4e52f92b… M7: the release binary starts clean, runs clean and stops clean` is **not an object here**: `git cat-file -t` fails, `git log --all` has no M7, a fresh `git fetch origin` brings nothing, and `git fsck --lost-found` finds no such dangling commit. `crates/duxfmt/` — the crate that commit's diff touched — does not exist, and neither do M7's e2e test names |
| the raylib commit §0 names | `8149222` is not an object either; the same-subject commit in this tree is `8ef4e52`, a different full hash |
| this tree's own `docs/status.md` | its milestone table still ends at "M5 complete", with LSP, cross-compilation and raylib as unnumbered rows above it |

Why it matters now rather than later: I built `L-1` there, so four commits of the language floor
(`4eeba8c` the operators, `dfbd3aa` and `410e359` the importer, `72d39eb` the example and docs) sit
on `12a4c54`. If the M7/M8 line is real and lives on another machine or another checkout, those four
need rebasing onto it and `docs/status.md` will conflict by hand, not by patch. If instead M7/M8 was
lost — the tree was reset, and `.git/ORIG_HEAD` is newer than this repo's last real commit — then
`DESIGN.md` §0 and §1 describe work that is not in the compiler I am gating M1 on, and the M7 items
(release-mode temporaries, the allocator's exit report, `duxc fmt` losing the header write) need
re-doing before the render tests that lean on them. (If it was a reset: `duxlang`'s
`.git/ORIG_HEAD` is stamped 2026-11-28 16:52, after the last commit in the history that is there.)

Please say which is authoritative, or point me at the checkout that has M7. Nothing here is blocked
on the answer for `L-1` — it passes its own suite either way — but `L-2` should not start on the
wrong lineage.
