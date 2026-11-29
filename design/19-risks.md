# xudlib design · §19 Risks, honestly

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§19**.

## 19. Risks, honestly

| Risk | Odds | What it does to the plan | Mitigation already in this design |
|---|---|---|---|
| **M0 slips, in whole or in part** | medium | R2 removed every workaround, so a slipped item is now a wait rather than a shim. L-2 (unions) slipping stalls M2 entirely; L-3 slipping costs the messenger, GLFW callbacks and audio streaming at once | M0 is ordered by dependency (§15) so partial delivery is still useful; L-5 has a named two-hour retreat (§8.11); each M0 item is independently testable in duxlang, so "M0 70 %" is a legible state and not a stalled engine |
| **L-1's design is wrong the first time** (precedence, or `\|` unusable in a struct literal) | medium | door 2's flag arithmetic reads badly or parses ambiguously, and the feature gets reverted after xudlib starts leaning on it | the M0 acceptance test for L-1 is *xudlib's own flag expressions* — §8.4's swapchain usage, the barrier masks, the component swizzle — written as duxlang tests before M1 starts |
| **The language floor makes duxlang a dependency of a game engine's schedule** | medium | engine progress now waits on language review, and your priorities are not mine | every M0 item is defensible without xudlib (bitwise ops, unions, callbacks, `pub`, `?` coercion are general-purpose), §15 keeps the cut line honest (L-7, L-12 stay out), and the engine's own CI is unaffected once M0 lands |
| **llvmpipe is the only device here** | certain | §14's numbers are unverifiable on this box, and driver-specific behaviour (MSAA resolve, formats, present modes) is untested | tests assert statistics, not pixels; every budget says "on one real GPU"; `ADMIN.md` asks for a machine with a GPU and a session |
| **No display server** | certain | M3's interactive path cannot be run by me at all | headless parity for every example (§13.5), plus the `ADMIN.md` request |
| **Dynamic rendering on an older Mesa/loader** | low | a whole milestone's assumptions | 1.3 floor; the loader here reports 1.4.350 and validation is installed |
| **Scope creep toward an editor or a 2D path** | high, forever | the design's simplicity argument evaporates | §1.1's non-goals, `[Q-20]`, and tools-as-CLI-only (§9.4) |
| **Both doors public at once means door 2 docs lag the code** | medium, by R4's own construction | an undocumented Vulkan surface is worse than a private one: users reach past the engine into something nobody wrote down | `doccheck` fails the build (§13.1), and §8's naming rules are the review checklist; if it hurts, that is information about §8's surface area |
| **The frame arena makes a long-lived allocation look frame-scoped** | medium | a use-after-free that only appears in release | `game.PERSISTENT` is explicit; the debug allocator guards the arena; the leak gate (§13.4) runs on the same code |
| **Pipeline creation hitches look like engine bugs** | medium | user reports of stutter during play | `pipelines created this frame` in the overlay, `[Q-11]`, and the §14 budget that no example creates one after frame 3 |
| **64 lights is more shader work than the budget allows on weak GPUs** | medium, and R5 owns the choice | the light loop is the per-fragment cost a player feels first | the cull pass is in M5 rather than later; the cluster size and light cap are engine constants, so a game can dial 16 lights on a weak device without an API change |

---

