# Graph unfolding

Explore the computational universe: how complexity emerges from a single vertex.
Mathematics, computer science and physics. Prefer logical and mathematical analysis, use
computation to check results, and give diagrams with the reasoning at every step.

The rule: U(G, r) takes the paths and lassos of G from r (a walk may stay put), and merges
equal (end vertex, length) pairs. G_1 is one vertex and G_{k+1} = U(G_k, r_k).
Notes write 0^ω and 0^w for the same history; search for both.

The causal graph has events (steps and jumps) as its nodes, not the nodes of the graphs:
[causal](research/docs/causal.md), section 1 and "The causal graph of a walk".

**Start here** when orchestrating or opening a thread: the [master prompt](research/docs/master-prompt.md)
(mission, standards of evidence, working cycle) and the [plan](research/docs/plan.md).

**Reference structure:** the [total unfolding](research/docs/total-unfolding.md) of a single
vertex, every infinite walk that jumps one graph further instead of repeating. It is a subject of
its own, about the rule itself; higher-order rules only use it as a point of comparison.

## Where to look

Work is on `main`, under `research/`: one pull request for each piece of work. Open it,
push the author's corrections and follow-ups to it, and leave it open while they are still
giving feedback; merge once the piece has settled. Do not open a new one for each revision.
Read only what the task needs.

| Task | Read |
| --- | --- |
| **Start and vocabulary** | |
| the mission, how to work, standards | [master-prompt](research/docs/master-prompt.md) |
| what is known, and how | [findings](research/docs/findings.md): results by strength of proof, then open questions |
| choosing what to do next | [plan](research/docs/plan.md): the argument so far, open questions ranked |
| terms, notation, diagram style | [conventions](research/docs/conventions.md), [notation](research/docs/notation.md) |
| **The rule and its structure** | |
| the total unfolding: every infinite walk that jumps instead of repeating | [total-unfolding](research/docs/total-unfolding.md) |
| total unfoldings of the other rules | [total-unfolding-rules](research/docs/total-unfolding-rules.md) |
| causal order, the asynchronous property, edge signatures, birth order | [causal](research/docs/causal.md) |
| the lattice under every rule, rules as stopping times | [lattice](research/docs/lattice.md) |
| stopping rules and every combination of them | [stopping-rules](research/docs/stopping-rules.md) |
| projections, spectra, reflections, flat copies of G in U(G, r) | [geometry](research/docs/geometry.md) |
| limits of histories | [limit](research/docs/limit.md), [structure](research/docs/structure.md) (also categories, grammars) |
| **Growth and path lengths** | |
| growth of the graphs | [rooted-growth](research/docs/rooted-growth.md) (Theorem D), [growth-constant](research/docs/growth-constant.md) (how it depends on the history), [ingredients](research/docs/ingredients.md), [cuts](research/docs/cuts.md) |
| longest paths, the size of G7 | [path-lengths](research/docs/path-lengths.md) |
| gaps in path lengths | [gap-free](research/docs/gap-free.md) (false), [gap-origin](research/docs/gap-origin.md) (open) |
| **Prediction and hardness** | |
| computational hardness | [shortcut](research/docs/shortcut.md), [shortcut-histories](research/docs/shortcut-histories.md), [window](research/docs/window.md) |
| the repeated edge rule: longest walks, whether it has a shortcut | [edge-rule](research/docs/edge-rule.md) |
| complex behaviour: depth, local limits, walk entropy, each defined | [complexity](research/docs/complexity.md) |
| **Walks and higher-order rules** | |
| random walks, pairs of walks, motion | [walks](research/docs/walks.md) |
| walks on the joined histories, every root at once | [join](research/docs/join.md) |
| higher-order rules: union of histories, walks between levels, no repeat vs one repeat | [higher-order](research/docs/higher-order.md) |
| **Other rules** | |
| the other three variants | [variants](research/docs/variants.md) |
| other clocks: every lasso taking the same time, merging by i mod m, ... | [clocks](research/docs/clocks.md) |
| unfolding without stays | [no-stay](research/docs/no-stay.md) |
| other rules for what counts as the repeat (trails, shared memory), joined graphs | [memories](research/docs/memories.md) |
| **Code, proofs and background** | |
| related work | [literature](research/docs/literature.md) |
| computing, or reusing results | [mojo](research/mojo/README.md); read [storage](research/docs/storage.md) before recomputing a history |
| Lean proofs | [lean](research/lean/README.md), [the core](research/lean/Unfolding/README.md) |
| the long write-up | [working-document](research/docs/working-document.md) |
| testing how well agents find context | [agent-tasks](research/docs/agent-tasks.md) |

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
- `check-all`   adds the slower claim checks and the Lean build (about 6 minutes)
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
- A new note goes in `research/docs/` and in the table above; a new Mojo program goes in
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
