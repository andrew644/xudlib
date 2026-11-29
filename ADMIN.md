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

Gates: everything. Until then every command in this repo must be written with the long path.

## 2. Set `DUX_STDLIB` in the dev shell profile

`DUX_STDLIB` must name **the tree that holds `std/`**, not `std/` itself:

```
export DUX_STDLIB=$HOME/repos/duxlang
```

`…/duxlang/std` produces `the standard library does not ship std/c in this build yet — looked for it
at std/c.dux`, which reads like a missing feature rather than a wrong path. Gates: any program that
imports `std/c` or `std/mem`, i.e. §9.5 and therefore M1.

## 3. Install the single-header C libraries xudlib needs, or refuse and I will vendor them

Missing on this box, all four needed by `DESIGN.md` §9.1:

| Header | Used by | Notes |
|---|---|---|
| `cgltf.h` | glTF loading (M5) | MIT; `dnf install cgltf-devel` or drop the header in `/usr/include` |
| `miniaudio.h` | audio (M9, `[Q-19]`) | public domain/MIT |
| `spirv_reflect.h` | not needed in v1 (§8.11 declares bindings in Dux) — only if you want it later | MIT |
| `volk.h` / `vk_mem_alloc.h` | **not** wanted: volk is blocked by L-3 (function-pointer typedefs) and VMA is C++, which the Dux interop cannot cross | asking only so the record shows they were considered |

Already installed and used as-is: `stb_image.h`, `stb_image_write.h`, `stb_truetype.h`,
`vulkan/vulkan.h`, `GLFW/glfw3.h`. `[Q-08]` is the decision to vendor instead of install; if you do
nothing, I vendor `cgltf.h` and `miniaudio.h` under `src/native/` with their licence headers.

## 4. Give me a graphical session, or accept headless-only verification

`DISPLAY` and `WAYLAND_DISPLAY` are unset and `XDG_SESSION_TYPE=tty`, so no windowed example can be
run here. There is no `Xvfb` installed either. This blocks human verification of M2 and every
interactive example after it — `DESIGN.md` §13.5 makes the headless path carry the automated proof,
but "the window opens and the cube spins" still needs eyes somewhere.

Any one of these is enough: a Wayland/X11 session I can be pointed at, `dnf install xorg-x11-server-Xvfb`
so `xvfb-run` can host GLFW's X11 backend, or an explicit instruction that windowed examples are
verified by you rather than by me.

## 5. A real GPU, when there is one to have

The only Vulkan device here is `llvmpipe (LLVM 23.1.5, 256 bits)` — a CPU device. It is a fine
correctness target (headless frames, validation, the §13.3 render tests all work on it today) and a
useless performance target: nothing in `DESIGN.md` §14 can be measured against it, and driver-specific
behaviour (MSAA resolve, format support, present modes) is untested. Requesting a machine or a
discrete GPU I can run the examples on before M4's budget review.

## 6. Optional tooling, nice to have and not blocking

- `glslc` (convenience; `glslangValidator -V` is present and is what §8.11 actually uses)
- `spirv-cross` (reading someone else's SPIR-V while debugging; nothing in the engine needs it)
- `dxc` (only if HLSL ever becomes a shader input)
- `vulkan-tools` is installed (`vulkaninfo` works) — no action, recorded so the §3 table is auditable
- `VK_LAYER_KHRONOS_validation` is installed at
  `/usr/share/vulkan/explicit_layer.d/VkLayer_khronos_validation.json` — no action, and §8.15
  depends on it
