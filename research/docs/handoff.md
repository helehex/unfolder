# Handoff (2026-12-26)

## Where things stand
- The main write-up is `working-document.md`, exported from the claude.ai doc
  https://claude.ai/artifact/P3uRC3CbG7AkX65bAejdE9 . From now on treat one of
  the two as the source; they will not sync by themselves.
- The newest results are in their own notes: `rooted-growth.md` (Theorem D),
  `gap-free.md` (false for general roots) and `limit.md` (the 01^ω limit). The write-up's
  Section 11 has nodes as depth words, the letter rule and moving origins.

## The current framework in five lines
1. A node of G_k is a word of depths. pi deletes the last letter.
2. One step satisfies P + L = delta_r + z (I + A) P (paths P, lassos L).
3. U(G, r) is the tree of paths and lassos glued by (end, depth).
4. A node's children are 1 + the path lengths at its neighbours. Where these have no gaps,
   two longest-path numbers and a distance give them; that fails at some roots.
5. Moving origin 01^w: same rule with distances from the leaf root; prepending a letter (Phi) gives the limit.

## Symmetries and notation (2026-12-26)
Write-up with diagrams: https://claude.ai/artifact/AZ8frNSWkbqAitFN9mWkJt . Status in
`findings.md`, code in `../mojo/`, proofs in `../lean/`. Notation there is proposed, not
yet agreed.

## Suggested next steps
1. Settle gap-free from the origin (the general conjecture is false, `gap-free.md`). The
   three-number form of the letter rule, and any way of building G7 from longest paths
   alone, rest on it; the other proved results do not.
2. Find how the longest path l changes from a word to its children.
3. Add fast path-length search to the Mojo library (`../mojo/`, `../mojo-plan.md`).
4. Formalise more of the basics in Lean (`../lean/README.md`).

The current list of things to try is in `plan.md`.

## Loose ends
- `findings.md` marks "proved" results. Those not marked "Lean" are hand arguments.
- Some older results in the write-up were not re-run while preparing this repo;
  `make verify` covers only what `src/verify.py` asserts.
- Figures are TikZ from Mojo (`mojo/README.md`): `draw.mojo` for any history,
  `draw_figures.mojo` for the write-up. Some older SVGs have no Mojo source yet. Some scripts in
  `archive/` now draw newer variants that were never put into the document.
- Stationary, signature and replay figures use birth arrows, so some point back in time.
- Deferred by the author: whether definitions go in one section or near first use.
- A `.tex` version of the write-up is wanted eventually.
- The Mojo code and the Godot project now live in `legacy/`. It may be read, but not
  written to or removed from (see `../../CLAUDE.md`).
- `legacy/mojo/nova` dates from 2024 and uses Magic and older Mojo syntax; expect to update it.
- `../../RESULTS.md` agrees with the sizes here (its depth column counts levels, so it is one more
  than the deepest depth; its history labels are its own).
- `flake.nix` has not been built or tested.
- The terms table in the write-up (Section 12) still lists proposals.
