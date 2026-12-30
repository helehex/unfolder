# Findings, by how each is known

One list, checked through on 2026-12-29. A result sits under the weakest
link of its proof. Details and proofs are in the linked notes.

```mermaid
flowchart LR
  A["1. Lean kernel"] --> B["2. Lean with native_decide<br/>also trusts the compiler"]
  B --> C["3. by hand<br/>some use a computed case"]
  C --> D["4. computer only<br/>in the stated scope"]
  D --> E["5. conjectured or open"]
```

"Current rule" means rooted, edges undirected, stays allowed.

## Gap-free at a glance

| Where | Root | Gap-free? | How known |
| --- | --- | --- | --- |
| G1 to G5, every history | every | yes | computer, all paths |
| G6 | some | **no**, so false in general | Lean, `native_decide` |
| G6 of 0^ω | origin | yes | computer ([`path-lengths.md`](paths/path-lengths.md)) |
| every 0/1 history | next root | open; yes if `Missing` holds | Lean reduction ([`gaps.md`](paths/gaps.md)) |
| G6 of 01^ω | next root | none found below length 320 | randomised, so not a proof |
| G7 onwards | some | open: whether a gap survives into later graphs | [`gaps.md`](paths/gaps.md), first half, section 7 |

## 1. Proved in Lean (standard axioms only)

| Result | Lean | Note |
| --- | --- | --- |
| **The rule** | | |
| Automorphisms of (G, r) lift to U(G, r); the core of local lifts | `edge_lift`, `localLift_adj` | the step from orbits of pieces is by hand |
| Unfolding forgets its seed: after R leaf steps the ball of radius R about the root is fixed | `forgets_seed` | [`structure.md`](rule/structure.md) |
| One more origin step anywhere in a 0/1 history gives a graph containing the old one, root to root | `stutter`, `stutter_ball` | [`compute.md`](hardness/compute.md) |
| The copy of G is a retract of U(G, r); the flat copies of G form a distributive lattice; with a bridge at r there are exactly two | `copy_retract`, `Section.sup`, `two_sections` | [`geometry.md`](rule/geometry.md) |
| Every history: a node comes strictly after the vertex under it on the clock depth + sum of (root depth + 1) | `Traced.later` | [`causal.md`](rule/causal.md) |
| Birth arrows are graded: every edge changes both depth and the number of stays in its ancestry by 1 | `Traced.diagonal` | [`causal.md`](rule/causal.md) |
| In a Horn program with causes earlier, an event is in every causal past exactly when some move cannot be derived without it | `avoidable_iff` | [`proofs.md`](rule/proofs.md) |
| A past: an edge of U(G) needs the edge it walks and a path of its length; three sides of a square do not give a path of length 1 along the fourth | `unfold_needs`, `hasPath_of_unique`, `threeSides_no_path` | [`causal.md`](rule/causal.md) |
| Total unfolding: its walks are the paths and lassos from the roots of the graphs of all histories; merged, the nodes and edges of those graphs, plus the jumps; every step carries a signature | `reach_iff`, `label_iff`, `arrow_iff`, `Step.signature` | [`total-unfolding.md`](rule/total-unfolding.md) |
| The even-choice walker (`lazy.mojo`), as a Lean model with its node ids and memos: the moves it picks among are exactly the rule's moves from where it stands, each once, up to 2³² − 1 moves; the model matches the Mojo code node for node on 30 540 walks (that match is by computer) | `exact_moves`, `run_exact`, `run_complete`, `pick_even` | [`total-unfolding.md`](rule/total-unfolding.md), "The walker is exact" |
| At most 2^(t-1) labels of the total unfolding end at time t | `labels_at_time` | [`total-unfolding.md`](rule/total-unfolding.md) |
| The merge has a path that no walk takes; every move of a walk takes one tick | `no_walk`, `Step.tick` | [`total-unfolding.md`](rule/total-unfolding.md) |
| A list of labels can be tested for the lasso rule without building a graph: `check` says yes exactly when some walk takes them | `Check.check_iff` | [`total-unfolding.md`](rule/total-unfolding.md) |
| The longest chain in one past outside another obeys the triangle inequality and vanishes exactly on the causal order, so a + b is a metric on events ([`causal.md`](rule/causal.md), "Spacetime") | `Interval.lean` | [`causal.md`](rule/causal.md) |
| What a jump costs only renames the nodes of the total unfolding, and adds the cost times the levels gained to every path | `JumpCost.lean` | [`causal.md`](rule/causal.md) |
| **Growth** | | |
| Current rule along 0^w: at least 2^(k-1) nodes | `rootedForgot_lower` | |
| **Theorem D**: current rule, every history, k >= 519: G_k contains L(80x, 16x), x = 2^(2^(k-519)) | `theorem_D`, `theorem_D_size` | [`rooted-growth.md`](growth/rooted-growth.md) |
| Detour lemma: each free neighbour along a path adds 2 | `detour` | [`limit.md`](growth/limit.md) |
| U-turn lemma: two paths that stay apart give a long path down one and up the other | `uturn` | [`limit.md`](growth/limit.md) |
| Current rule, every history: \|G_(k+1)\| = \|G_k\|^(2 - o(1)) | `eventually_almost_square`, `slow_le` | [`rooted-growth.md`](growth/rooted-growth.md) |
| Any memory that admits all self-avoiding paths: every history is at least doubly exponential | `theorem_E`, `Remembered.grows` | [`ingredients.md`](growth/ingredients.md) |
| Arrows forgotten on m steps (keeping steps about the origin): G_k contains the lattice of the m-th step | `theorem_F` | [`ingredients.md`](growth/ingredients.md) |
| No merging: every history gives trees with (3^(k-1)+1)/2 nodes | `unmerged_tree_size` | [`ingredients.md`](growth/ingredients.md) |
| Arrows kept: every step at most doubles. Any memory: balls of G_k have at most (2R+1)^(k-1) nodes | `kept_at_most_doubles`, `Remembered.balls` | [`ingredients.md`](growth/ingredients.md) |
| **Path lengths and gaps** | | |
| The origin of an unfolding is never split | `origin_unsplit` | [`gaps.md`](paths/gaps.md) |
| `Missing` implies gap-free from the next root in every 0/1 history | `gapFree_of_missing` | |
| A path has at most (nodes outside I) + (neighbours of I) + 1 nodes; on a two-coloured graph, I independent lifts to an independent set of U(G, r), and every path length gives U(G, r) a leaf | `IsPath.length_le_independent`, `lift_independent`, `stay_leaf` | [`window.md`](paths/window.md) |
| Two-coloured G, d ∈ D(v), next root elsewhere: the longest path to the stay child (v, d+1) is one more than to (v, d) (by hand from `stay_leaf`) | `stay_leaf` | [`window.md`](paths/window.md) |
| **Walks and higher-order rules** | | |
| The edges of U(G, r) are the orbit steps of r under all choice functions, up to the first repeat | `unfold_adj_iff_orbit` | [`walks.md`](walks/walks.md) |
| Any graph whose nodes have times one apart along edges: the values t(root) + length of paths to v are every other number from t(v) to the largest, over all roots | `every_other_time_of_roots` | [`join.md`](walks/join.md) |
| **Other rules** | | |
| Monotonicity: more arrows or starts give a larger U | `Hom.unfold` | [`variants.md`](other-rules/variants.md) |
| Arrows kept: rooted gives binomial trees (history 0^w), rootless gives Catalan numbers | `theorem_A`, `theorem_B` | |
| Rootless, undirected: a path of length L gives one of length (L+1)(floor(L/2)+1); growth is doubly exponential | `theorem_C`, `theorem_C_growth` | |
| Without stays, every history from one edge has L(80x, 16x), x = 2^(2^j), in G'_(4130+j) | `theorem_G` | [`no-stay.md`](other-rules/no-stay.md) |
| On a two-coloured graph, all that stays add to U(G, r) are leaves | `stay_node_is_leaf` | [`no-stay.md`](other-rules/no-stay.md) |
| Repeated directed edge rule, every finite connected graph and root: D(u) is every length from dist to A - dist and no other (A = directed edges and stays) | `arcLengths_iff` | [`repeat-rules.md`](other-rules/repeat-rules.md) |
| The repeated edge and repeated directed edge rules are memories, so Theorem E covers them; a directed trail absorbs any unused stay or two-way edge it touches | `edgeTrails`, `arcTrails`, `trail_add_loop`, `trail_add_edge` | [`repeat-rules.md`](other-rules/repeat-rules.md) |

## 2. Proved in Lean with `native_decide`

| Result | Lean | Note |
| --- | --- | --- |
| **Path lengths and gaps** | | |
| **Gap-free is false**: some sixth graph has lengths 1 and 7 but not 3 or 5 | `not_gap_free` | the proof uses 0^w; the statement does not name it |
| Unfolding does not preserve gap-freeness (the domino) | `domino_unfolds_to_a_gap` | [`gaps.md`](paths/gaps.md) |
| The three-number letter rule fails for a deep root of a sixth graph | `letter_rule_fails` | |
| For an arbitrary graph, `Missing` without its hypothesis is false (two squares sharing a corner) | `bowtie_unfolds_to_a_gap` | [`gaps.md`](paths/gaps.md) |

## 3. Proved by hand

| Result | Also uses |
| --- | --- |
| **The rule** | |
| With no stopping rule, the distance in every G_k, about any roots, is the lattice distance of the depth words | [`lattice.md`](rule/lattice.md) |
| Every enabling of a walk holds its birth lines; for a walk that never passes G5 they are its one minimal enabling | [`causal.md`](rule/causal.md) |
| Events (steps and jumps) are caused by the walk to their tip and the edge walked; all causes are earlier, and G_(k+1) lags G_k by at most the root depth in layers | [`causal.md`](rule/causal.md) |
| Events picked one at a time, evenly among the open ones, do not have a uniform walker's odds: the first move out of `[1,2]` is 4/9, 4/9, 1/9, not 1/3 each | [`causal.md`](rule/causal.md) |
| The clock is the earliest time each node can be built; so each graph may lag the one before by its root depth + 1 | [`causal.md`](rule/causal.md) |
| At causal time t at most 2^(t-1) nodes are built, in every history | [`causal.md`](rule/causal.md) |
| A history's labels (lists of times) are its depth words plus one vector per graph, so edges, signatures, birth nodes and orders agree; merged over histories they are the total unfolding | the merge checked to label length 3, [`notation.md`](rule/notation.md) |
| Every signature pattern occurs at every birth level, in every history; \|edges of G_(k+1)\| >= 2 \|edges of G_k\| + \|G_k\| | [`causal.md`](rule/causal.md) |
| Depth two-colours every G_k; a node's distance from the origin is its depth | two-colouring also in Lean, `Rooted.twoColoured` |
| Delta(v,d) is odd exactly for stays; the delay-0 nodes are a copy of G; a delay of 3 or more needs a cycle | |
| The longest common prefix of an edge's endpoints is the vertex that stayed to make it | also checked to G5, and G6 of 0^w, 01^w |
| A tree with n >= 2 vertices and L non-root leaves unfolds to cycle rank L-1 | |
| Children of x are 1 + the path lengths at its neighbours (plus 0 at the root); two ranges from (e, l, M) when there are no gaps | |
| P + L = delta_r + z(I+A)P, for the path and lasso counts | node set checked to G5 |
| U is a functor on root-keeping embeddings, not on all homomorphisms; (U, pi) is copointed | |
| Periodic history with a leaf step: exactly one fixed point; the colimits of 0^w along iota and Phi differ | [`structure.md`](rule/structure.md) |
| Pushed down to G, the edges of U(G, r) are weighted by Δ(I+A) + (I+A)Δ, Δ = diag\|D(v)\|; spectra of G_k and G_(k+1) interlace | [`geometry.md`](rule/geometry.md) |
| In the merged total unfolding, a node of time t whose label has t − x entries is 2x edges from [1, …, t], because a step and a jump commute | also checked on all 44 289 nodes to t = 16 ([`total-unfolding.md`](rule/total-unfolding.md), "Steps as space") |
| No cause has more steps or more jumps than its effect | the converse fails: of such pairs in one history to G5, 40% are related, computed ([`causal.md`](rule/causal.md), "Spacetime") |
| Every graph of every history, under any rule joining (v, d) and (w, d±1) only for w = v or v — w, lies in the unfolding lattice; over a seed H it is (L_k(H) with loops) × line, and every unfolding after the seed is two-coloured | [`lattice.md`](rule/lattice.md) |
| No stopping rule: reset merge counts deep inside are B_1^x_1 ⋯ B_k^x_k with B_(j+1) = B_j^2 + 2 (1, 3, 11, 123, …); no reset, the level 2 edge is the Riordan numbers; the walks of t moves of the total unfolding are 2^(Θ(t^2)) | [`lattice.md`](rule/lattice.md), "Walks with no stopping rule" |
| No stopping rule: a step needs any one event into its tail and the step it walks; y may cause x exactly when x can be walked to from y after its jumps, so side causes add no order | [`causal.md`](rule/causal.md), section 6 |
| No stopping rule: the return counts of G4 on 0^ω (walks on the whole G3) are not D-finite, having exponent 1 + 2π/arccos(−1/5) | theorems of Denisov and Wachtel, and Bostan, Raschel and Salvy, cited, not re-proved; exponent 4.5456 computed |
| From a connected seed with an edge, the always-origin history is at least as large as the one from a vertex, so doubly exponential | monotonicity and Theorem D ([`lattice.md`](rule/lattice.md), "Other seeds") |
| No context-free word language gives the depth words | Theorem D |
| No hyperedge replacement and no confluent vertex replacement (C-edNCE) grammar generates the G_k | Theorem D; theorems of Seese and of Gurski and Wanke |
| **Growth** | |
| c <= 0.1455 after six origin roots: every path length of G_k gives G_(k+1) a leaf, and a path uses two leaves at most | the table of D on G6 and the bound on \|G7\|; [`growth-constant.md`](growth/growth-constant.md) |
| Size at least doubles at every step, for every root | |
| 01^w converges to a locally finite G_inf = U(G_inf, leaf), the only such graph | [`limit.md`](growth/limit.md) |
| Walks cut at C \|G\|^b steps, C large enough for b: rate log2(1+min(b,1)) for every b > 0. Cuts below every power are not doubly exponential | Theorem D; re-derived by the audit for b < 1; b >= 1 is the uncut rule ([`cuts.md`](growth/cuts.md)) |
| **The growth constant c = lim log2\|G_k\|/2^k depends on the history**: >= 0.1219 after six origin roots, <= 0.1157 after another choice of seven; >= 0.0195 always | computed lattices and size bounds; computer start for 0.0195 ([`growth-constant.md`](growth/growth-constant.md)) |
| A lattice L(M, H) in G gives L(~MH/2, ~MH/2) in U(G, r), every root | paths checked by program ([`growth-constant.md`](growth/growth-constant.md)) |
| Along the always-origin history c/2 < c' < c, so \|G_(k-1)\| < \|G'_k\| < \|G_k\| for large k (G' without stays) | computed lattices ([`growth-constant.md`](growth/growth-constant.md)) |
| Every node of G_k starts a path of \|G_k\|^(1-o(1)) edges; c is upper semicontinuous | `eventually_almost_square` ([`growth-constant.md`](growth/growth-constant.md)) |
| Walks never stopping: nodes 0 = d_1 <= ... <= d_k, polynomial growth. No merging: trees with (3^(k-1)+1)/2 nodes | [`ingredients.md`](growth/ingredients.md), section 3 |
| Its shells grow at rate exactly 2, with 0.401 < kappa <= 631/1536 | computed terms give the bounds on kappa |
| a(n) <= S(n) - 14 - [n odd] for n >= 9; a path of length d+1+2k to (u, d) when u is late on a long path | a program checks the finite components |
| Every G_k of 01^w lies in G_inf; a path of length L gives one of length 2L-4 | |
| The origin's degree grows without bound along 0^w | |
| Theorem D from k >= 9: L(64x, 32x), x = 2^(2^(k-9)) | starting case by computer (twice, separate code) |
| Forgetting on a positive fraction of steps is doubly exponential; log2 of the size is at most k 2^m | `theorem_F` for the lower bound |
| **Path lengths and gaps** | |
| Deepest node of G_(k+1) = 1 + longest path of G_k | |
| **Prediction and hardness** | |
| Every computable history: description-length measures of G_k (Kolmogorov, sophistication, effective complexity) are O(log k) | [`complexity.md`](hardness/complexity.md) 2 |
| The current rule along 0^w: "is d in D(u)?" is in NE, so P = NP would make G_k buildable in time polynomial in its size; proving it cannot be proves E != NE, hence P != NP | squaring theorem ([`complexity.md`](hardness/complexity.md) 2) |
| IF almost every D(u) holds every length of its parity up to the maximum (unproved), a random node's neighbourhood in G_k converges in law; its degree is 2^(j+1) - 1 with probability 2^-(j+1) | [`complexity.md`](hardness/complexity.md) 3 |
| Repeated directed edge along 0^w: the degree of a random node tends to infinity, so there is no local limit | `arcLengths_iff` ([`complexity.md`](hardness/complexity.md) 3) |
| Computing U(G, r) from an arbitrary G is NP-hard | [`shortcut.md`](hardness/shortcut.md) |
| 0/1 histories: the ball of radius R about the root of G_k has at most C(k-1+R, R) nodes; for fixed R its nodes, its first-order properties and any property kept by root-keeping embeddings are decided by a finite (star-free) automaton reading the history. So those observables compute nothing hard | uses `stutter`, `forgets_seed`, McNaughton-Papert and Dickson's lemma ([`compute.md`](hardness/compute.md)) |
| Along 0^w, \|B_2(G_k)\| = k(k+1)/2 - 1 from k = 2: the repeats of the words 0, 01, 002, 012 | [`compute.md`](hardness/compute.md) |
| In the unfolding lattice, (x, d) with d of the parity opposite to e(x) is a node of G_(k+1) exactly when d − 1 ∈ D(x): the stay-parity slice of one cut is the path-length relation of the graph before it | [`shortcut.md`](hardness/shortcut.md), Part 3 |
| The copy of G in U(G, r) is induced, and path lengths only grow along it | [`shortcut.md`](hardness/shortcut.md) |
| A walk uniform in N[v] has the law of the orbit of r under a random map: a lasso v_0..v_n has probability prod 1/\|N[v_i]\| | [`complexity.md`](hardness/complexity.md) 4 |
| Repeated edge: in a band of levels of U(G, r), longest walks are Z − level (\|G\| even) or Z + level (\|G\| odd), one number Z, when the extra cost of the join is small beside the band (seen on G5, not proved for every k); along 0^w, c < 0.731 | theorem by hand, checked exactly on small prisms; the bound on c uses the computed G4 ([`edge-rule.md`](hardness/edge-rule.md)) |
| **Walks and higher-order rules** | |
| A uniform random lasso on G_k is short: E[tau] <= 2^(k-1) + 1/2 = O(log \|G_k\|), every history and root | [`walks.md`](walks/walks.md) |
| Along 0^w a random lasso gets arbitrarily long: P(tau > m on G_k) -> 1 for every m, so E[tau] is unbounded | [`walks.md`](walks/walks.md) |
| Merging walks by (end, time) keeps the law at each time (a Markov projection) | [`walks.md`](walks/walks.md) |
| At an alive non-origin node of G_(k+1), children >= parents; a dead node has no child | [`walks.md`](walks/walks.md) |
| Walks that may step up into U(G) and back, depth above = time and each switch one step: for bipartite G no walk returns, so every history is the current rule's | parity ([`higher-order.md`](walks/higher-order.md), section 2) |
| The join of all roots of a graph, and of all histories at one label length, has its arrows from v at every other time from t(v) + 1 to a largest one: no gaps; finding that largest is NP-hard on arbitrary graphs | [`join.md`](walks/join.md) |
| Φ (every root, merged by time) iterated from one vertex contains every history and is doubly exponential, \|W_(k+1)\| ≤ 3 \|W_k\|², so c_W = lim log₂\|W_k\| / 2^k exists, with 0.1219 ≤ c_W < 0.340 (the range uses computed lattices and sizes) | [`join.md`](walks/join.md) |
| **Other rules** | |
| Without stays, from k >= 10: \|G_(k-9)\| <= \|G'_k\| <= \|G_(k+1)\| | lower bound uses a computed start ([`no-stay.md`](other-rules/no-stay.md)) |
| Without stays, the always-origin history has no locally finite limit; `Missing` implies it is gap-free from its origin | [`no-stay.md`](other-rules/no-stay.md) |
| Loop-closing variant: F(2k-1) nodes for every history, and it stays asynchronous | [`variants.md`](other-rules/variants.md) |
| Each vertex-rule length l puts [l, 2l+1] into the trail rules' D(u); on a cycle the three rules' D(u) are explicit | [`repeat-rules.md`](other-rules/repeat-rules.md) |
| Longest walk with no repeated run of m = 2, 3 or 4 vertices, on every finite connected graph: a min-cost flow | the exchange and added cycles ([`memory-ladder.md`](other-rules/memory-ladder.md)) |
| m = 3: D(u) holds dist to L′(u) (longest balanced set holding every stay and there-and-back) and L(u) − \|V\| to L(u); G4 of 0^ω has 342459 nodes and 1947909 edges | the second part uses 104 computed flows ([`memory-ladder.md`](other-rules/memory-ladder.md)) |
| Under every memory, the largest degree of G_k is at most 2^k - 2 | [`repeat-rules.md`](other-rules/repeat-rules.md) |
| Repeated run of m vertices (m fixed), or repeated edge: log2\|G_k\| / 2^k has a positive limit, every history | Theorem D ([`repeat-rules.md`](other-rules/repeat-rules.md)) |
| Repeated directed edge along 0^w: a succession rule with one number per level; sizes come from binomial sums, c between 0.95 and 1; membership in G_k takes time polynomial in the bits of the word | exact sizes by computer for the bounds on c ([`repeat-rules.md`](other-rules/repeat-rules.md)) |
| Total unfolding with arrows kept: the labels are all lists with steps of 1 or 2 (Fibonacci many at each time); its walks are counted by the Motzkin numbers; their merges nest as the rules do | [`total-unfolding-rules.md`](other-rules/total-unfolding-rules.md) |
| The merged total unfolding of the current rule is doubly exponential in the label length k: \|G_(k+1)\| <= T_k <= 2^(2^k+k-1) | [`total-unfolding-rules.md`](other-rules/total-unfolding-rules.md) |
| A walk using each birth node once among its edges: at most 2B_k + 1 steps on G_k (B_k birth nodes on its edges), so log2\|G_k\| / 2^k → 0 along the always-origin history | [`repeat-rules.md`](other-rules/repeat-rules.md) |
| Once per loop length, or once per shape of every returning piece: the walk that returns on every graph returns twice and never again, its graph a path of 3 nodes for ever | [`repeat-rules.md`](other-rules/repeat-rules.md) 8.3 |
| One memory shared by all walks: Pell numbers along 0^w, \|G_(k+1)\| = 2\|G_k\| + \|G_(k-1)\| | [`repeat-rules.md`](other-rules/repeat-rules.md) |
| Towers joining each graph to its unfolding, by copy or projection, are doubly exponential | Theorem D ([`repeat-rules.md`](other-rules/repeat-rules.md)) |
| Other clocks: a fixed number m of readings gives \|G_k\| <= m^(k-1); i mod 2 gives the binomial trees; unit time reads the Farey sequence; the root gains one edge each time if the first step always reads the same | [`clocks.md`](other-rules/clocks.md) |
| Unit time: G is a minor of U_c(G, r); signatures are those of U; the longest path from the next root at least triples (less one) along 0^ω, so growth is at least exponential in every history | [`clocks.md`](other-rules/clocks.md) |

## 4. Checked by computer only

[`memory-ladder.md`](other-rules/memory-ladder.md): the longest walk is a flow at m = 5, 6 too (rooted graphs to 6 vertices at m = 5, random graphs with hubs at both); at m = 3, D(u) is an interval on rooted graphs to 7 vertices.

[`clocks.md`](other-rules/clocks.md): sizes along 0^ω under nine clocks, to G5 and in places G7.

[`clocks.md`](other-rules/clocks.md): every history of unit time to G5: 108 histories, 32 shapes, union by label 2, 6, 40, 2556 nodes.

[`lattice.md`](rule/lattice.md): every combination of seven stopping rules gives one of 14 histories along 0^ω, or an infinite G2 (column alone).

[`lattice.md`](rule/lattice.md), "Walks with no stopping rule": the return exponent of G5 is about 9.33; a walk choosing evenly has a mean level close to log_2 of its moves (200 walks to 10 000); all walks alike, about 0.31 of the moves are jumps (to 19 moves).

[`causal.md`](rule/causal.md), section 6: birth lines cause every walk on G2 and G3 but not every walk on G4 (from 6 moves), with up to 5 minimal causal graphs at 8 moves; what every way of causing a node shares is only the walk up to its first pause (to time 12).

[`repeat-rules.md`](other-rules/repeat-rules.md), section 7: a walk ending on its first repeated vertex, **or** birth node among its edges, gives, along 0^ω, 3·2^(k−2) − 1 nodes and a longest path of k − 1 steps (to G13; conjectured for all k). Neither rule alone grows that slowly.

[`causal.md`](rule/causal.md), section 1: over every history to G4, merging events (steps and jumps) by label makes 518 false
causal chains of 671; merging by bisimulation gives 97 events with exactly the 153 chains of the walks.

[`causal.md`](rule/causal.md): every enabling of a walk holds the birth lines of its steps (by hand). To G6 the
shortest walks needing more have 8 moves, and the shortest with two minimal enablings have 10 (every walk to G6 of at
most 10 moves). A single step, over all walks, can have several. A walk's causal graph (the events that make each node
stepped from, too) is unique for every walk to G5, and the shortest walks to G6 with two have 9 moves
([`check_pasts.mojo`](../mojo/check_pasts.mojo), from the definition alone, agreeing with the library to G5).

[`total-unfolding.md`](rule/total-unfolding.md): the walks that jump instead of repeating, merged by label, give 1, 2, 7, 39 nodes at label lengths 0 to 3.

[`total-unfolding.md`](rule/total-unfolding.md), "Random walks": 1 140 881 walks of 12 moves and 89 253 161 of 14. Two walks
with even choices are on average 8.0 edges and 1.3 jumps apart after 16 moves (20 000 pairs). Fitted, not proved: the
mean gap in jumps grows as 0.07 t + 0.16 and the mean distance as 0.46 t + 0.65, over moves
10 to 20. At time 16 the merge very nearly follows an edge rule, level k with stays times a line of time (282 extra edges
of 141 694).

[`causal.md`](rule/causal.md), "Spacetime": under the proposed definitions (not accepted by Max) two events are timelike, spacelike or branchlike; of the pairs to t = 6,
1038, 1825 and 8918. With the timelike interval the longest causal chain,
69 of 1175 related pairs to `G4` are closer than their difference in time. The events up to t = 4 to 9 number
19, 51, 154, 513, 1902, 8000.

[`total-unfolding-rules.md`](other-rules/total-unfolding-rules.md): sizes of the merged total unfoldings of the other rules.

[`higher-order.md`](walks/higher-order.md): the union of all histories has 30 of its graphs' nodes and 76 of 88 allowed edges at k = 4 (to k = 5); sizes under the repeated column rule and without repeats. Proved there by hand: the repeated depth rule gives the Pell numbers, and walking the union contains it. Walks that step back: every variant is at least doubly exponential, and those where the depth above never falls, or is the time, have the current rule's squaring (by hand, Theorem D); merging histories on the causal clock fills the lattice less (to k = 5). Max's higher-order rule on granular walks gives 1, 5, 40 nodes from a point; it contains U of its input, so it is at least doubly exponential (by hand, Theorem E).

| Result | Scope |
| --- | --- |
| Every column of G4, G5, G6 of 0^w is two gap-free runs; down a column ℓ(u, d) of G6 has a few plateaus and is not monotone; no feature of radius 2 of u in G5, nor the last 3 letters of its word, fixes the column's profile (29 profiles for 42 orbits of 59 nodes) | G4 to G6 of 0^w ([`shortcut.md`](hardness/shortcut.md), Part 3) |
| Nodes along 0^w: 1, 2, 5, 12, 59, 1189; edges 0, 1, 4, 13, 79, 2115 | G1..G6, rechecked from the README definition |
| Nodes along 01^w: 1, 2, 5, 13, 42, 365; edges 0, 1, 4, 13, 51, 586 | same |
| Taking every choice of every walk gives every graph of every history to G6 (5948 G6 graphs, node for node, edge for edge, birth arrow for birth arrow), with G2 to G5 built asynchronously in random order and each G5 finished before G6 is walked from it | every root list to G6 (`check_walk_graphs.mojo`) |
| Distinct G2..G6: 1, 1, 4, 39, 1412; 5948 root sequences reach G6 | all, rechecked |
| Gap-free for every root of G1..G5 (1457 cases up to symmetry) | all paths, rechecked |
| 595 of the 1412 sixth graphs have an edge on a cycle but on no square | all, rechecked |
| (G, r) is recoverable from U(G, r) | the 276 connected rooted two-colourable graphs up to 7 vertices, rechecked; all 481 connected rooted graphs up to 6 ([`repeat-rules.md`](other-rules/repeat-rules.md)) |
| The largest matching of the core of G6 (584 nodes) has 249 edges, so a path in the core has at most 499 nodes (known: 491); G5: 25 against 24. The nodes outside its cover are the core nodes of 34 whole columns of G5. Lifting an independent set of G_k bounds the longest path of G_(k+1) by 9, 31, 531 edges against 7, 24, 493 (lemma by hand, two steps in Lean) | G5 and G6 of 0^w ([`window.md`](paths/window.md), section "What bounds the core") |
| Column levels of G6 over G5: a dead column not next to the origin is 1 + the largest neighbour level (33); live columns are 487 at odd distance, 486 at distance 2, 488 at 4 and 6, with one exception (0.0.1.2.4) | G6 of 0^w ([`window.md`](paths/window.md), "Column levels") |
| Over the 177 histories with at most 450 nodes in G6, the levels of the live columns differ by at most 5, and a path on 0.378 to 0.429 of the nodes exists | paths found by search (lower bounds) ([`window.md`](paths/window.md), "Other histories") |
| G6 of 0^w from its origin: D(v) has no gaps at any node; exact at 1180 of 1189 nodes; longest path 493 ([`path-lengths.md`](paths/path-lengths.md)) | paths saved; upper bounds by integer certificates |
| G7 of 0^ω has 566,182 to 566,198 nodes, 1,288,582 to 1,288,624 edges, depth 494 | from D on G6: saved paths and integer certificates, 9 lengths open ([`path-lengths.md`](paths/path-lengths.md)) |
| No gaps from the origin of G6 of 01^w below length 320 | randomised; unfilled means not found, not absent |
| Shells of G_inf: 1, 2, 3, 5, 9, 15, 27, 55, 108, 210, 421, ... | to depth 16; rechecked to depth 10 |
| No automorphism of U(G, r) moves the origin, except when U is one edge | all 1457 steps to G6, and 0^w, 01^w to G6 ([`geometry.md`](rule/geometry.md)) |
| Uniform walk on G_k: the entropy of its end node is 5.3 bits on G6 of 0^w (next graph: 19.1 bits of nodes) and 2.33 along 01^w | exact to G5, sampled on G6 ([`complexity.md`](hardness/complexity.md) 4) |
| Stable colour-refinement classes of G_k are its vertex orbits | G1..G6 of 0^w and 01^w |
| Birth order is not determined by (G, origin): automorphisms reverse birth arrows | G3 to G6 of 0^w, 01^w ([`causal.md`](rule/causal.md)) |
| Walks backwards only on edges born in the latest graph: 5 2^(k-3) nodes; latest two: 2792, 9328 at G9, G10 | to G10 |
| Twin swaps generate the root-fixing automorphisms of G2..G5 of 0^w | those graphs |
| Phi is isometric | to G5 |
| Sizes of histories over other seeds | an edge, paths, a triangle, a square, K4 ([`lattice.md`](rule/lattice.md), "Other seeds") |
| The merged-state search (end, reachable unvisited region) does not reach G6: over 4×10⁷ states on a 45-vertex block of a part of it, 584 in the whole main block ([`structure.md`](rule/structure.md)) | parts of G6 of 0^ω; the whole is extrapolated |

Without stays: some (G'5, root) has a gap (44 of 4580, none earlier); 3318 <= \|G'7\| <= 3751 along
the origin ([`no-stay.md`](other-rules/no-stay.md)).

Longest path from the root in G1..G6:

- 0^w: 0, 1, 2, 7, 24, 493 ([`path-lengths.md`](paths/path-lengths.md))
- 01^w: 0, 1, 3, 7, 17, >= 141
- (01)^w, G1..G5: 0, 1, 2, 8, 23
- The joined histories ([`join.md`](walks/join.md)): the times over every node of the merge have no
  holes up to label length 5; walking the merge gives 7, 43, 816 nodes against 7, 39, 386;
  W_k has 1, 2, 7, 43, 1051 nodes

## 5. Conjectured or open

| Statement | Evidence |
| --- | --- |
| **The rule** | |
| Two random walks of the total unfolding drift apart linearly, in jumps, in label time and in distance ([`total-unfolding.md`](rule/total-unfolding.md)) | fits to 20 steps, 20 000 pairs; the distance by the edge rule, not exact |
| Shortest paths in the merged total unfolding never need times later than their ends ([`total-unfolding.md`](rule/total-unfolding.md)) | 26 000 distances to step 12, cuts 12, 14, 16 |
| Nodes of the always-origin history built at time t are a positive fraction (about 0.4496) of 2^(t-1) ([`causal.md`](rule/causal.md)) | t <= 16 |
| For G with an edge, U(G, r) has exactly two flat copies of G if and only if r is on a bridge ([`geometry.md`](rule/geometry.md)) | every step to G6; 4-cycle has four |
| Twin swaps and local lifts generate Aut U; every automorphism preserves the copy of G | 1457 history cases, 490089 labelled rooted graphs up to 7 vertices, 100000 random graphs on 8 to 12. The second is false with odd cycles; swaps with lifts alone are not enough (square) |
| **Growth** | |
| a(n) = 2a(n-1) + (-1)^n in G_inf, n >= 10 | equality to n = 16 |
| **Path lengths and gaps** | |
| `Missing`: one unfolding step keeps gap-freeness at the origin if the old origin does not split the graph ([`gaps.md`](paths/gaps.md)). It gives: every G_k of every 0/1 history is gap-free from its next root | all graphs to 8 vertices (some larger cases skipped), random graphs at short lengths |
| Window question: in G_k of 0^w every far node has a longest path within a constant of the maximum | G5 and G6 ([`window.md`](paths/window.md)) |
| l_(k+1) >= l_k^2 / 3 for longest paths | the values above |
| **Prediction and hardness** | |
| Repeated edge rule: a quick way to Z_k, the near end of each graph, and an extra cost of order \|G_k\| for every k ([`edge-rule.md`](hardness/edge-rule.md)) | G4 and G5 of 0^w |
| Is there a shortcut for "is this word a node?" | yes for a fixed distance from the root (0/1 histories; the automaton exists but is not constructed); nothing either way beyond. Through the lattice the only free part is ℓ, and it is not read off a neighbourhood ([`shortcut.md`](hardness/shortcut.md), Part 3) |
| Every node within distance R of the root comes, by forgetting and by repeating columns, from a 0/1 history of length at most 2R ([`compute.md`](hardness/compute.md)) | R <= 4, words to length 11 to 13 |
| Can a choice of roots compute? | not by a node query or a first-order or embedding-kept property within a fixed distance of the root (0/1 histories); open otherwise ([`compute.md`](hardness/compute.md)) |

Also open:

- Are the length sets full almost everywhere (hypothesis F, which would settle the local limit)?
  Does the walk's law converge along 01^w ([`complexity.md`](hardness/complexity.md) 4)? For that: is the random lasso on the limit graph finite with
  probability 1? Along 0^w, does tau/k converge in law ([`walks.md`](walks/walks.md))?
- When each root is the end of a random lasso, does the ball about the root converge in law?
  Is the growth constant almost surely the same ([`walks.md`](walks/walks.md))?
- How does the longest path l change from a word to its children?
- Is (G, r) always recoverable from U(G, r)? If so, histories never merge.
- Exactly which histories have a replay?
- Which histories settle (converge locally)? Answered for periodic histories with a leaf
  step whose roots are the origin or its stay leaf ([`structure.md`](rule/structure.md)). Deeper
  roots are open.
- What survives if the stopping rule changes (second repeat)?
- Is the growth constant continuous in the history? Which history has the largest? Do lattices
  account for all of it ([`growth-constant.md`](growth/growth-constant.md))?
- Without stays: does any history have a locally finite limit?
- Does a gap survive in every later graph? Which edges of U(G, r) lie on a square?

[`memory-ladder.md`](other-rules/memory-ladder.md): **conjectured**, for every m ≥ 2 the longest walk with no repeated run of m is a flow; at m = 3, D(u) is an interval.
