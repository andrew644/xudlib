# xudlib design · §15 What xudlib needs from duxlang (measured on this box): the M0 case

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§15 (prose)**.

## 15. What xudlib needs from duxlang (measured on this box)

`AGENTS.md`: if Dux lacks a feature or has a bug, fix it in duxlang first. Ruling R2 makes that
sentence the schedule rather than a courtesy: **this section is the scope of M0**, and M0 runs in
`~/repos/duxlang` before engine code exists. Every row is therefore a work item with a home repo and
an acceptance test rather than a complaint, and each "evidence" cell is a command that was run here,
with its output in Appendix A. Dux is at M8 with cinterop, `dux test`, `dux fmt`, `dux cimports` and
`[deps]` working; what follows is the residue between that and engine code.

What R2 deletes from this document is worth naming, because it is the whole reason the question was
worth asking: the C flag shim (§8.4's `⚑`), `src/vk/render_shim.h` (§8.6), "direct loader calls
because proc addresses do not cross" (§8.2), the generated-C-header SPIR-V route (§8.11), the
no-debug-messenger apology (§8.15), whole-files-only audio (§12), and the directory-convention answer
to visibility (§4.3). Door 2's thinness — the argument for building this engine rather than wrapping
one — depends on M0 landing first.


Two things this list does **not** contain, and that is the good news a design document should
record: **no allocation-model gap** (Dux already has contexts, arenas, `free`, and a debug allocator
that catches leaks, which is the whole §4.2 frame model), and **no module-system gap** (`[deps]` +
`import "xud/game"` works across directories today, verified). The blockers are all in the
C-interop and expression surface — narrow, well-specified, and each one testable in duxlang's own
suite without a GPU.

**The M0 order**, which is a dependency order and not a preference: ~~**L-1**~~ **→ L-2 → L-9(the
bug) → L-5 → L-3 → L-13 → L-4 → L-8 → L-6 → L-10 → L-11**, and then M1 starts. L-1 landed on
2026-11-29, so the order now opens at L-2 (C unions), which is what the first frame's clear value
and descriptor writes wait on. L-9's precedence fix goes early because it is a small parser change
that every probe in this document currently has to step over.

**The cut line.** L-7 (SIMD) and L-12 (operator overloading) are **not** in M0: §14's budgets are
met scalar, §6 argues method style reads better in game code, and either one turns a prerequisite
into a language project. They are listed here so the cut is visible instead of silent — and if the
boundary assumed in the ruling table in [DESIGN.md](../DESIGN.md) is wrong, this is the paragraph to
overrule.

Every M0 item ships with (a) tests in duxlang's own suite, (b) an `example/*.dux` entry where the
feature is teachable, and (c) one probe from Appendix A converted into a `#[test]` that would have
failed before the change — the cheapest possible proof that xudlib's prerequisite really arrived.
---

