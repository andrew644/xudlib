# xudlib design · §2 Where xudlib sits

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§2**.

## 2. Where xudlib sits

| | **raylib** | **xudlibc** | **xudlib** (this repo) |
|---|---|---|---|
| Language | C | C11 | **Dux** |
| Backend | OpenGL | Vulkan 1.3 | **Vulkan 1.3** |
| API shape | immediate, globals | `XudResult` + out-params | **values + `Result<T, E>`, methods on records** |
| Editor | none | none | **none (by design)** |
| Built for | teaching | teaching + reference | **games, and tests that prove frames** |

**Decision [D1]: xudlib does not link, include, or wrap xudlibc.** It is a Dux engine that
happens to share a rendering target with a C library the owner already owns. The reasons are
written down so the decision is not quietly reversed:

- Wrapping xudlibc makes xudlib a *binding layer*, which is the one thing Dux's C interop exists
  to avoid needing. The engine's value is its frame model, resource model and ergonomics — all
  of which live above the `Vk*` calls.
- A C core under a Dux API means every design conversation ends at a C struct boundary, and the
  language's `Option`/`Result`/`context` story has to be re-invented in that C.
- xudlibc *is* still used, three ways: **(a)** its public header is the API-shape reference for
  door 1 (names, semantics, module split — the same way raylib is for xudlibc); **(b)** its
  Vulkan sequencing and its stage roadmap are prior art to copy decisions from, not code;
  **(c)** its examples are a ready-made checklist of what door 1 must be able to express.

raylib stays what it already is: an API-shape reference, never included, never linked.

---

