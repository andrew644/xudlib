# xudlib design · §17 Open questions — grill me (Q-12 – Q-23)

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§17 table 2/2**.

*The table continues the one in the part before it; header repeated so the file reads alone.*

| # | Question | Why it matters | Default if unanswered |
|---|---|---|---|
| **[Q-12]** | **Is the pass set in §8.12 the right v1 set** — shadow, main+resolve, bloom ×2, tonemap, overlay — **or is bloom cut** so the frame is shadow, main, tonemap, overlay? | Three passes and two mip chains is the bulk of the post code; cutting bloom removes ~600 lines and an HDR-format argument | Keep bloom; it is the cheapest visible win a 3D engine gets |
| **[Q-13]** | **Confirm ray tracing, mesh shaders, deferred and GI are out of v1** (§8.16), or name the milestone where one becomes in scope | xudlibc's roadmap puts RT last with "most memory, most new code"; if you want it early, §8.9's descriptor plan and §8.12's pass list change now | **CLOSED by R6:** see the ruling table in [DESIGN.md](../DESIGN.md) and §18 |
| **[Q-14]** | **`VK_KHR_descriptor_buffer`: adopt when it is core/promoted, or stay with descriptor sets?** | Bindless-by-address would delete §8.9's set 0 and §8.10's buffer binding, which is a lot of the engine's middle | Descriptor sets in v1; revisit at 1.4+ with the extension widespread |
| **[Q-15]** | **`u32` indices always, or `u16` when a mesh fits?** (§8.10) | `u16` halves index bandwidth for the 90 % of meshes under 65 k vertices, at the cost of a second pipeline-adjacent fact (index type) in the vertex-layout key | `u32` in v1; `u16` as a `mesh.set_index_format` opt-in once §14's budget shows index bandwidth mattering |
| **[Q-16]** | **How far does text have to go?** §11 is ASCII+BMP, no shaping, no bidi, no fallback fonts. Real shaping is HarfBuzz (C, but big) or a font atlas from a tool | Localisation is a product decision, not an engine one | ASCII + Latin-1 in v1, an explicit `xud/text/shaping` later item; `[ADMIN.md]` note if you want HarfBuzz now |
| **[Q-17]** | **Is the loop contract in §4.2 right — `begin_frame()`/`end_frame(cam)`, with the arena rebinding that implies?** Alternatives: a closure taking a closure (`g.frame(dt, body)`), or the calls spread out (`g.begin(); …; g.submit()`). | It is the one API decision every user touches 60 times a second, and the arena semantics are invisible until they bite | The two-call form, plus `g.frame(dt, body)` as sugar for people who prefer it |
| **[Q-18]** | **Does the engine own `main`?** `game.start(..)` inside the user's `main` (this doc) vs the engine's `run(desc, callbacks)` owning it | Callback style is easier to teach and harder to grow (state has to live in a captured record); explicit `main` is what L-3's missing callbacks force anyway | Explicit `main`, `game.start` in it |
| **[Q-19]** | **Audio in v1, and `miniaudio` vendored?** (§12) | It is one milestone of the nine and the only one with a hard language dependency (streaming callback) | **CLOSED by R7:** see the ruling table in [DESIGN.md](../DESIGN.md) and §18 |
| **[Q-20]** | **No immediate-mode UI (§11) — confirmed?** A stat line and a HUD are covered; a widget toolkit is not | ImGui is C++, which the interop rules exclude; a Dux-native widget layer is a project | Confirmed no; `xud/ui` is a post-1.0 conversation |
| **[Q-21]** | **Screenshots and golden images: checked into git, or generated on demand?** | Goldens in git make CI diffable and make every visual change a reviewable diff — and they also make a Mesa upgrade a 40-file commit | Generated on demand + statistical assertions (§13.3); 6 small goldens checked in as fixtures |
| **[Q-22]** | **Versioning: does door 1 freeze at 1.0 while door 2 keeps moving?** | Door 2 exposes Vulkan, and Vulkan grows; door 1 must not churn | Door 1 frozen at 1.0 (additive only), door 2 additive-with-deprecation, both documented per release |
| **[Q-23]** | **Where does the error type a game has to `match` live?** `xud/gfx`'s signatures return `error.Error`, which sits in `src/vk/error` — below the `xud/` line §5 draws — so a program that wants to handle a failure rather than `panic` on it imports past the public boundary to name the type | It is the first thing every caller of door 1 or door 2 hits, `pub` cannot hide it (L-4), and M4 publishes the rest of door 1 on top of whichever answer this is | Move it to `xud/error` (or the prelude) before M4 freezes door 1; §4.4's enum is unchanged either way, only its address moves |

Three questions the document answers without asking, so you can overrule them if the answer is
wrong: there is no editor (`todo.md` says so); there is no 2D path; and `llvmpipe` is an accepted
test target rather than a supported "low spec" — the §14 budgets are never claimed against it.

---

