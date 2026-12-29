# Graph unfolding

Explore the computational universe: how complexity emerges from a single vertex.
Mathematics, computer science and physics. Prefer logical and mathematical analysis, use
computation to check results, and give diagrams with the reasoning at every step.

The rule: U(G, r) takes the paths and lassos of G from r (a walk may stay put), and merges
equal (end vertex, length) pairs. G_1 is one vertex and G_{k+1} = U(G_k, r_k).
Notes write 0^ω and 0^w for the same history; search for both.

The causal graph has events (steps and jumps) as its nodes, not the nodes of the graphs:
[causal](research/docs/rule/causal.md), section 1 and "The causal graph of a walk".

**Start here** when orchestrating or opening a thread: the [master prompt](research/docs/master-prompt.md)
(mission, standards of evidence, working cycle) and the [plan](research/docs/plan.md).

**Reference structure:** the [total unfolding](research/docs/rule/total-unfolding.md) of a single
vertex, every infinite walk that jumps one graph further instead of repeating. It is a subject of
its own, about the rule itself; higher-order rules only use it as a point of comparison.

## Where to look

Work is on `main`, under `research/`: one pull request for each piece of work. Open it,
push the author's corrections and follow-ups to it, and leave it open while they are still
giving feedback; merge once the piece has settled. Do not open a new one for each revision.
Read only what the task needs.

Notes are in `research/docs/`: the pages that cut across everything at the top, then one folder per theme.

| Task | Read |
| --- | --- |
| **Across themes** (`docs/`) | |
| the mission, how to work, standards | [master-prompt](research/docs/master-prompt.md) |
| what is known, and how (verified) | [findings](research/docs/findings.md): by strength of proof and theme, then open questions |
| choosing what to do next (guesses, ranking) | [plan](research/docs/plan.md): the argument so far, open questions ranked |
| terms, symbols, diagram style, where a statement goes | [conventions](research/docs/conventions.md) |
| related work, with sources | [literature](research/docs/literature.md) |
| stored results: read before recomputing a history | [storage](research/docs/storage.md) |
| testing how well agents find context | [agent-tasks](research/docs/agent-tasks.md) |
| **The rule and its structure** (`docs/rule/`) | |
| the rule, projection, node kinds, copies, depth words | [basics](research/docs/rule/basics.md) |
| definitions and notation | [notation](research/docs/rule/notation.md) |
| the total unfolding: every infinite walk that jumps instead of repeating | [total-unfolding](research/docs/rule/total-unfolding.md) |
| causal order, the asynchronous property, edge signatures, birth order, spacetime | [causal](research/docs/rule/causal.md) |
| causal pasts as proofs: Horn clauses, provenance circuit, how deep they can be traced, ideas to speed it up | [proofs](research/docs/rule/proofs.md) |
| the lattice under every rule; stopping rules and their combinations | [lattice](research/docs/rule/lattice.md) |
| projections, spectra, reflections, flat copies of G in U(G, r) | [geometry](research/docs/rule/geometry.md) |
| categories, functions, grammars | [structure](research/docs/rule/structure.md) |
| **Growth** (`docs/growth/`) | |
| doubly exponential growth | [rooted-growth](research/docs/growth/rooted-growth.md) (Theorem D), [ingredients](research/docs/growth/ingredients.md) (what it needs), [cuts](research/docs/growth/cuts.md) (cut walks) |
| the constant, and how it depends on the history | [growth-constant](research/docs/growth/growth-constant.md) |
| the limit graph of 01^ω | [limit](research/docs/growth/limit.md) |
| **Path lengths** (`docs/paths/`) | |
| longest paths, the size of G7 | [path-lengths](research/docs/paths/path-lengths.md) |
| gaps in path lengths: false in general, open from the origin | [gaps](research/docs/paths/gaps.md) |
| why long paths are flat: core and pendants | [window](research/docs/paths/window.md) |
| **Prediction and hardness** (`docs/hardness/`) | |
| is there a shortcut? | [shortcut](research/docs/hardness/shortcut.md) |
| can a choice of roots compute? what the neighbourhood of the root remembers | [compute](research/docs/hardness/compute.md) |
| the repeated edge rule: longest walks, whether it has a shortcut | [edge-rule](research/docs/hardness/edge-rule.md) |
| complex behaviour: depth, local limits, walk entropy, each defined | [complexity](research/docs/hardness/complexity.md) |
| **Walks** (`docs/walks/`) | |
| random walks, pairs of walks, motion | [walks](research/docs/walks/walks.md) |
| walks on the joined histories, every root at once | [join](research/docs/walks/join.md) |
| higher-order rules | [higher-order](research/docs/walks/higher-order.md) |
| **Other rules** (`docs/other-rules/`) | |
| the other three variants | [variants](research/docs/other-rules/variants.md) |
| unfolding without stays | [no-stay](research/docs/other-rules/no-stay.md) |
| what counts as the repeat: trails, shared memory, joined graphs | [repeat-rules](research/docs/other-rules/repeat-rules.md) |
| remembering the last m vertices: shift registers, the longest walk as a flow | [memory-ladder](research/docs/other-rules/memory-ladder.md) |
| other clocks: equal-time lassos, merging by i mod m | [clocks](research/docs/other-rules/clocks.md) |
| total unfoldings of the other rules | [total-unfolding-rules](research/docs/other-rules/total-unfolding-rules.md) |
| **Code and proofs** | |
| Mojo programs | [mojo](research/mojo/README.md) |
| Lean proofs | [lean](research/lean/README.md), [the core](research/lean/Unfolding/README.md) |

Code and folder map: [research/README.md](research/README.md).

## Figures
Every figure, including a copy sent to the author, follows this list
([conventions](research/docs/conventions.md) has the details):

- [ ] added to the repo only if it clearly explains a single idea and a note shows it, with
      the text that gives its context; otherwise written to `build/`
- [ ] TikZ first, made with the Mojo tool ([mojo](research/mojo/README.md)), never drawn as
      SVG or PNG
- [ ] rendered only when needed: SVG for a note, transparent PNG for chat, nothing for a draft
- [ ] transparent background, readable on light and dark
- [ ] small nodes, and smaller text before bigger nodes
- [ ] wide spacing, every edge easy to follow
- [ ] birth arrows
- [ ] dead nodes dashed
- [ ] PNG copies made with `mojo run -I mojo mojo/export_png.mojo figures/x.svg /mnt/project-files/figures/x.png`
      (or `draw.mojo --png` for a history no note shows), never exported any other way

## Commands (run inside `research/`)
`mojo run tasks.mojo <task>`:
- `check`       docs links and index, figure backgrounds, then the Mojo tests
- `check-all`   adds the slower claim checks, the Lean build and `check-walker` (about 7 minutes)
- `check-walker` the walker of `lazy.mojo` against its proved Lean model (about 1 minute)
- `bench-compare <commit>`  time the slow paths against an earlier commit
- `verify`      quick re-check of the main claims, by a second plain implementation
- `figures`     redraw the figures of the notes (needs LaTeX, see the Mojo README)

`cd lean && lake build` checks the proofs.

Toolchains, if missing: `python3 -m venv /tmp/mojo && /tmp/mojo/bin/pip install mojo`
(tested with 1.3.0). Lean 4.33.0, no Mathlib: unpack `lean-4.33.0-linux.zip` from the
leanprover/lean4 release on GitHub.
Put it on PATH (`export PATH=/tmp/mojo/bin:$PATH`): `tasks.mojo` calls `mojo`.
The code is Mojo and Lean: add no Python, C or make.
Figure checks and export: `apt-get install librsvg2-bin imagemagick`.
Rendering a figure (also `draw.mojo --png`): `apt-get install texlive-latex-recommended
texlive-pictures texlive-fonts-recommended poppler-utils`.

## Keeping it tidy
- One home for each statement: a result is in `findings.md` (by strength of evidence), a guess
  or ranked question in `plan.md`, published work in `literature.md`, detail in its topic note.
  Elsewhere, link to it.
- A new result goes in `findings.md`, under the weakest link of its proof.
- A new note goes in its theme folder under `research/docs/` and in the table above; extend an
  existing note before starting one; a new Mojo program goes in
  `research/mojo/README.md`. `check_docs.mojo` fails otherwise.
- Correct or remove a statement a result has overtaken. Do not add a second note on it.
- `research/archive/` and `legacy/` are old material, skipped by the search tool
  (`.ignore`). Search them only by naming the folder.

## legacy/
It holds the old Mojo library and the Godot unfolder. Reading is fine. Never write, edit,
move or remove anything under it, by file tool or shell. `.claude/settings.json` denies
edits and the common removal commands, but that is only a backstop: cloud project threads
do not apply it. The code is outdated (2024 syntax): write new code in `research/mojo/`.

## How to work with the author
- The author is very familiar with Mojo. Ask instead of doing unnecessary work.
- Prefer Mojo for code (https://mojolang.org/nightly/docs/) and Lean for proofs
  (https://lean-lang.org/learn/).
- If they are wrong about something, push back. The goal is to find what is true.
- Use existing terminology and connect to similar ideas wherever possible.
- Convey ideas in the simplest way possible.
- Say how each claim is known: proved, checked by computer (with scope), or conjectured.
