# Can an agent find what it needs?

The test for the project's layout. Each task starts from [`CLAUDE.md`](../../CLAUDE.md)
(5 KB) alone. It passes if the files it points to give a correct answer, and nothing on the
way says otherwise.

| # | Task | Should need |
| --- | --- | --- |
| 1 | Is every G_k gap-free? | `findings.md`, `gap-free.md` (16 KB). False from G6; open from the origin |
| 2 | How many nodes has G7 of 0^ω? | `path-lengths.md` (5 KB). 566,182 to 566,198 |
| 3 | Send a picture of the history 0 00 011 0110 | `mojo/README.md`, head of `mojo/draw.mojo` (8 KB) |
| 4 | Prove a new lemma about U in Lean | `lean/README.md`, `lean/Unfolding/README.md`, `Basic.lean` |
| 5 | Pick the next thing to work on | `plan.md`, "Open questions" |
| 6 | Add a Mojo program or a note, and pass the checks | `CLAUDE.md`, `mojo/README.md` |

After a change to the layout, or when the author asks, walk the tasks again. No schedule: the author runs it by hand.
Add a task when a real thread failed to find something.

## Results

| Date | Method | Found | Fixed |
| --- | --- | --- | --- |
| 2026-12-26 | by hand, by an agent that already knew the repo (weak evidence) | task 2 met an old G7 bound in `storage.md` and `no-stay.md`; task 4 met a Lean target list that stopped at Theorem C, and no map of the Lean files; `plan.md` listed the result store as not built | all four; `check_docs.mojo` now also requires the Lean file map |
| 2026-12-26 | six fresh agents, one task each, about 340k tokens in all, at most 80 s each | all six succeeded (14 to 31 KB read). Friction: gap-free answer spread over four sections; thin G7 row; "G5 only" after G6 was done; no TeX packages in the toolchain lines; Lean files and two-colouring mislabelled; no pointer to the history function; a done task listed as in progress | all of these. Left: the plan has no single ranked list of next tasks (a research choice) |
| 2026-12-28 | weekly run: tasks 1, 4, 5, 6 with fresh agents, about 270k tokens, after 41 merged PRs | all four succeeded. Reading has grown (task 1: 45 KB, was 30; `findings.md` 22 KB). Friction: two rows missing from the gap-free table; `shortcut.md` stated as fact what `shortcut-histories.md` calls unproved; shared Lean lemmas hard to find | all three. Left: `Missing` is not in the plan's ranked table (a research choice) |
