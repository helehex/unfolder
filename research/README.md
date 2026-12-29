# Research notes

The notes are indexed by task in [`../CLAUDE.md`](../CLAUDE.md). This page maps the folders.

| Path | Contents |
| --- | --- |
| `docs/` | notes in theme folders (`rule`, `growth`, `paths`, `hardness`, `walks`, `other-rules`); start with [findings](docs/findings.md) and the [plan](docs/plan.md) |
| `mojo/` | Mojo library, checks and figure programs ([README](mojo/README.md)) |
| `lean/` | Lean proofs ([README](lean/README.md)) |
| `tasks.mojo` | the project's commands: `mojo run tasks.mojo check` |
| `experiments/` | programs behind particular claims, named in the notes |
| `lengths/` | bounds on the longest paths of G6 and the certificates for them |
| `witnesses/` | saved paths that prove lengths exist |
| `store/` | computed path-length sets ([format](docs/storage.md)) |
| `figures/` | generated diagrams; do not edit by hand |
| `archive/` | old TikZ sources and the first results table, unmaintained |

**Reference structure:** the [total unfolding](docs/rule/total-unfolding.md) of a single vertex.

## The framework in five lines
1. A node of G_k is a word of depths. pi deletes the last letter.
2. One step satisfies P + L = delta_r + z (I + A) P (paths P, lassos L).
3. U(G, r) is the tree of paths and lassos glued by (end, depth).
4. A node's children are 1 + the path lengths at its neighbours. Where these have no gaps,
   two longest-path numbers and a distance give them; that fails at some roots.
5. Moving origin 01^w: same rule with distances from the leaf root; prepending a letter
   (Phi) gives the limit.

## Loose ends
- `findings.md` marks results "proved by hand" where Lean has not checked them. Some older
  results in the write-up were not re-run; `mojo run tasks.mojo verify` covers only what
  `mojo/check_claims.mojo` asserts.
- The write-up was exported from a [claude.ai doc](https://claude.ai/artifact/P3uRC3CbG7AkX65bAejdE9);
  the two do not sync, so edit one. A `.tex` version is wanted eventually. Deferred by the
  author: whether definitions go in one section or near first use.
- The symmetry results also have a [write-up with diagrams](https://claude.ai/artifact/AZ8frNSWkbqAitFN9mWkJt).
- The code is Mojo and Lean. The upper bounds of G6 are checked from saved certificates; the
  solver that found them is not kept.
- `archive/original/` keeps the first `RESULTS.md` and `TODO.md`; their depth column and history labels
  are their own.
