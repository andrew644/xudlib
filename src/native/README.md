# `src/native` — the vendored headers (R3, §9.1)

A clone of this repository builds with no package manager. Two decoders are
what a game cannot work around — a model file and a sound device — so their
headers live here rather than on the system include path. Everything else
the engine reads (`stb_image`, `stb_image_write`, `stb_truetype`) is system
installed and named under `stb/`.

| header | version | where it came from | licence |
|---|---|---|---|
| `cgltf.h` | 1.15 | <https://github.com/jkuhlmann/cgltf> | MIT (the notice is at the end of the header) |
| `miniaudio.h` | — | joins for M9 (§12, R7) | public domain / MIT |

A header here is unmodified, so `diff` against upstream is the upgrade path.
`src/load/gltf.dux` is the only file that names cgltf (§9.2), and it selects
the implementation with `define: "CGLTF_IMPLEMENTATION"`, the way a C build
would.
