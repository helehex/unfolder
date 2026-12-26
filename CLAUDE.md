# Graph unfolding

Read `research/docs/handoff.md` first. It says where the work stands.

Layout: `research/` (notes, reference code, searches) is the active work.
`legacy/` holds the old Mojo library and the Godot unfolder, kept as reference material.

Reading and searching `legacy/` is fine. Never write, edit, move or remove anything
under it, by file tool or shell. `.claude/settings.json` denies edits and the common
removal commands, but that is only a backstop: cloud project threads do not apply it,
and a shell script can get round it. The Mojo code there is outdated (2024, old syntax):
read it for ideas, and write new code in `research/mojo/`.

## Project brief
Explore the computational universe: how complexity emerges from a single vertex.
Mathematics, computer science and physics. Prefer logical and mathematical
analysis, and use computation to check results. Give diagrams with the reasoning
at every step.

## How to work with the author
- The author is very familiar with Mojo. Ask instead of doing unnecessary work.
- Prefer Mojo for code (https://mojolang.org/nightly/docs/) and Lean for proofs
  (https://lean-lang.org/learn/).
- If they are wrong about something, push back. The goal is to find what is true.
- Use existing terminology and connect to similar ideas wherever possible.
- Convey ideas in the simplest way possible.
- Say how each claim is known: proved, checked by computer (with scope), or conjectured.

## Conventions
See `research/docs/conventions.md`. In short: U(G, r); walks under this rule are "paths"
and "lassos"; time runs down the page; say earlier/later, not lower/higher.

## Commands (run inside `research/`)
- `make verify`   quick re-check of the main claims (Python 3, standard library)
- `make gapfree`  exhaustive gap-free test for all histories up to G5 (needs networkx, a C compiler)
- `make witness`  randomised search on G6 of 0^w (a few minutes)
