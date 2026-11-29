# xudlib design · §17 Open questions — grill me (Q-01 – Q-11)

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§17 table 1/2**.

## 17. Open questions — grill me

Seven of these were answered on 2026-11-28 (R1–R7 in [DESIGN.md](../DESIGN.md), rows marked **CLOSED**
below). The rest are still open, each with the default the document assumes if the answer is "you
choose", ordered by how much the answer would change the design.

| # | Question | Why it matters | Default if unanswered |
|---|---|---|---|
| **[Q-01]** | **Is xudlib independent of xudlibc, or does it replace it?** D1 says: no link, no wrap, xudlibc stays the C teaching library and the API-shape reference. The alternative — a C core shared by both — is a different document. | It decides whether the whole backend is written in Dux (this document) or in C behind a Dux facade | **CLOSED by R1:** see the ruling table in [DESIGN.md](../DESIGN.md) and §18 |
| **[Q-02]** | ~~Which door is the priority for the first release?~~ *Asked as: door 1 complete with door 2 "present but undocumented", or both public at once.* | The answer sets how much documentation each milestone owes, and whether door 2 users get a stable surface before 1.0 | **CLOSED by R4:** see the ruling table in [DESIGN.md](../DESIGN.md) and §18 |
| **[Q-03]** | **How much duxlang work do you want me to do, and in what order?** §15's order (L-1 → L-2 → L-9bug → L-5 → L-3) is xudlib-centric. L-1 (bitwise ops) is a compiler-wide feature whose precedence and typing you would have to bless | AGENTS.md makes duxlang the place to fix gaps, so this is a scope question about *your* language roadmap vs *this* engine's schedule | **CLOSED by R2:** see the ruling table in [DESIGN.md](../DESIGN.md) and §18 |
| **[Q-04]** | **Methods forever, or fund operator overloading (L-12)?** §6 chose `a.cross(b)`, `m.point(v)`, `mat.mul(other)` | It is the difference between `Vec3` code that reads like raylib and code that reads like a shader | Method style, permanently |
| **[Q-05]** | **Is `pub` (L-4) a prerequisite for v1?** Without it the door-1/door-2 boundary is a directory convention plus review | If yes, M1 does not start until duxlang grows visibility | **answered by R2:** see the ruling table in [DESIGN.md](../DESIGN.md) and §18 |
| **[Q-06]** | **Light ambition:** 1 directional + 64 point + 16 spot forward-clustered (§8.13), or the honest small engine: 1 + 8 + 4 and no clustering? | The big numbers cost a storage buffer, a light-cull path, and shader variants; the small numbers cost a game that cannot light a dungeon | **CLOSED by R5:** see the ruling table in [DESIGN.md](../DESIGN.md) and §18 |
| **[Q-07]** | **Which platform is the floor — Linux/X11, Linux/Wayland, or both?** GLFW picks, and both work in principle, but this box has no display server so neither has been proven here | It decides what "the examples run" means, and whether raw Wayland (§7, Q-09) matters | Both, GLFW-mediated; Wayland-only machines get a documented `GDK_BACKEND`/`WAYLAND_DISPLAY` note |
| **[Q-08]** | **Install the missing single-header libraries, or vendor them under `src/native/`?** Missing today: `cgltf.h`, `miniaudio.h` (`stb_*` are already installed) | Vendoring makes the repo self-contained and reviewable; installing keeps the tree clean and follows the xudlibc pattern | **CLOSED by R3:** see the ruling table in [DESIGN.md](../DESIGN.md) and §18 |
| **[Q-09]** | **Raw Wayland later, or never?** GLFW gives a surface and 90 % of what is needed; the other 10 % is fractional scale, HDR/DRM formats, and IME | A second platform backend is a project | Never in v1; revisit when a game needs what GLFW will not expose |
| **[Q-10]** | **Is the generated Dux SPIR-V table (§8.11 option 1) acceptable as the shipping form, or do you want the bytes in a data section generated from C?** R2 made the Dux table the default; the question left is whether you like it | Binary layout, "one binary" packaging, and whether `assets/` must ship with a game | Generated `src/gen/shaders_spv.dux`, directory override for debug only |
| **[Q-11]** | **How eager is the pipeline cache?** Fully lazy (hitch on first sight of a material), or warm-from-manifest at load (slower start, no hitch)? | It is the difference between "the game stutters when the first orc appears" and "the game takes 400 ms longer to start" | Lazy in v1 + the overlay's `pipelines created this frame` line so the symptom is visible; warm-from-manifest behind a door-1 flag |
