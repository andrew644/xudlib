# xudlib design · §13 Testing: an engine is only "simple" if a mistake is cheap to find — the gate, ring 1

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§13 – §13.2**.

## 13. Testing: an engine is only "simple" if a mistake is cheap to find

`AGENTS.md` says write unit tests where possible and do not commit unless they pass. For a renderer
that rule needs a definition of "possible", so here it is, in five rings.

### 13.1 The gate

```
duxc test                    # ring 1: pure-CPU unit tests, no device              → must pass
shaders/build.sh && shaders/validate.sh              # ring 2: SPIR-V + spirv-val         → must pass
tests/render/run.sh          # ring 3: headless frames on llvmpipe + image diff    → must pass
tools/doccheck               # ring 4: every public decl documented (R4)           → must pass
duxc build --release examples/*.dux                  # ring 5: the example set, headless → must build and run
```

CI runs all five. Rings 1 and 2 are cheap enough to run on every save; ring 3 takes seconds,
not minutes, because it renders 1–3 frames per case at 256×256; ring 4 exists because of R4 — door
2 is a published API from the first commit, so "documented" cannot be a later milestone, and a
public declaration with no entry in `docs/api/` fails the build in the commit that added it.
`AGENTS.md` forbids comments in the code, so the documentation a public declaration owes is a
section of `docs/api/<module>.md` rather than a doc comment, and the module table in
`docs/api/README.md` says which modules are published, which are `deferred to M<n>`, and which are
`dropped` — a new `xud/<name>.dux` with no row fails too, so the ring cannot be sidestepped by
adding to the surface. `tools/doccheck --self-test` tests the checker itself and runs first; ring 4
costs no compile, which is why it sits high in the list.

### 13.2 Ring 1 — pure functions, no device, no display (the majority of the tests)

Everything the engine can compute without a `VkDevice` gets a test, and the module boundaries in
§5 exist partly so this is possible. The list, because these are the bugs that actually ship:

| Under test | The case that earns its keep |
|---|---|
| `math` | `perspective` against hand-computed NDC corners; `inverted` of a singular matrix returns `None`; `compose`/`decompose` round-trip; quaternion→matrix matches a table; the Y-flip and 0..1 depth are where §6 says they are |
| `alloc` (byte-range state machine) | overlapping free-list reuse; 256 B alignment of every returned offset; the wrap case in the staging ring; `stats()` after a known alloc/free sequence; a 0-byte request; a request larger than the block |
| `layout` | set/push layouts against a hand-written expected stride table, so a push-constant change cannot silently exceed 128 B (§8.9) |
| `barrier` | the ledger never records the same transition twice in a frame (§8.5); the queue-family transfer pair is symmetric |
| `upload` | row padding for 3×RGB and 1×RGBA at odd widths (the 4-byte rule, §8.10) |
| `gltf` | parse a checked-in 2 KB `.glb` fixture: node TRS, one skin, one animated channel, `alphaMode: MASK`; a truncated file is `Malformed`, not a crash |
| `scene` | frustum cull accepts/rejects a known AABB set; sort produces a stable, expected bucket order; a hidden subtree skips its children |
| `camera` | `pick_ray` at the four viewport corners hits the four expected frustum corners; pitch clamp |
| `collision` | ray/AABB slab edge cases (origin inside, exactly touching), swept-sphere against one box, `resolve_aabb` axis choice |
| `handles` | generation bump on free; `OutOfHandles` at capacity; a foreign handle is rejected in the debug build |
| `text` | atlas packing does not overlap; a codepoint inserted twice returns the same rect; `measure` of an empty string is zero |
| `spirv table` | the generated table's first word is `0x07230203` and the declared word count matches the bytes (§8.11) — catches a stale build, which is the failure mode of generated data |

