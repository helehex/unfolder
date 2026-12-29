"""The cut of the unfolding lattice, G_(k+1) of 0^w over G_k (docs/hardness/lattice-cut.md).

    mojo run -I mojo experiments/lattice_cut.mojo      (from research/)

For k = 3, 4, 5 (exact) and k = 6 (the saved table, lower bounds), per graph G:
1. the column of a node u of G in the next graph: its depths in G_(k+1) are
   parity run A, d = 1 + D(w) for w a neighbour, and run B, d = 1 + D(u) (the stays).
   How many columns have a gap inside a run?
2. how far the longest path l changes along one edge of G, against distance;
3. how local l is: rounds of colour refinement (root marked) before the classes
   are pure in (e, l), against the number of rounds until the colouring stops.
"""

from unfolding.graph import Graph, path_lengths
from unfolding.histories import stationary


def lengths(g: Graph) -> Tuple[List[Int], List[Int]]:
    """(e, l) of every vertex from node 0, exact."""
    var table = path_lengths(g, 0)
    var low = List[Int]()
    var high = List[Int]()
    for v in range(g.size()):
        var a = -1
        var b = -1
        for d in range(g.size()):
            if table[v][d]:
                if a < 0:
                    a = d
                b = d
        low.append(a)
        high.append(b)
    return (low^, high^)


def refine_rounds(g: Graph, value: List[Int]) raises -> Tuple[Int, Int]:
    """(rounds until colour classes are pure in `value`, rounds until stable).
    The colouring starts with the root alone; one round adds the multiset of neighbour colours."""
    var n = g.size()
    var colour = List[Int](length=n, fill=0)
    colour[0] = 1
    var classes = 2
    var pure = -1
    var r = 0
    while True:
        var ok = True
        var seen = Dict[Int, Int]()
        for v in range(n):
            var c = colour[v]
            if c in seen:
                if seen[c] != value[v]:
                    ok = False
                    break
            else:
                seen[c] = value[v]
        if ok and pure < 0:
            pure = r
        var keys = Dict[String, Int]()
        var next = List[Int](length=n, fill=0)
        for v in range(n):
            var around = List[Int]()
            for w in g.adj[v]:
                around.append(colour[w])
            sort(around)
            var key = String(colour[v])
            for c in around:
                key += "," + String(c)
            if key not in keys:
                keys[key] = len(keys)
            next[v] = keys[key]
        r += 1
        if len(keys) == classes:
            return (pure, r - 1)
        classes = len(keys)
        colour = next^


def classes_of(g: Graph) raises -> List[Int]:
    """Stable colour classes of g with the root marked: the orbits of the rooted graph (checked G1 to G6)."""
    var n = g.size()
    var colour = List[Int](length=n, fill=0)
    colour[0] = 1
    var count = 2
    while True:
        var keys = Dict[String, Int]()
        var next = List[Int](length=n, fill=0)
        for v in range(n):
            var around = List[Int]()
            for w in g.adj[v]:
                around.append(colour[w])
            sort(around)
            var key = String(colour[v])
            for c in around:
                key += "," + String(c)
            if key not in keys:
                keys[key] = len(keys)
            next[v] = keys[key]
        if len(keys) == count:
            return next^
        count = len(keys)
        colour = next^


def eccentricity(g: Graph) -> Int:
    var dist = List[Int](length=g.size(), fill=-1)
    dist[0] = 0
    var q: List[Int] = [0]
    var at = 0
    while at < len(q):
        for w in g.adj[q[at]]:
            if dist[w] < 0:
                dist[w] = dist[q[at]] + 1
                q.append(w)
        at += 1
    var far = 0
    for d in dist:
        far = max(far, d)
    return far


def columns(g: Graph, e: List[Int], l: List[Int]) -> Tuple[Int, Int]:
    """(columns of the next graph with a gap in a parity run, columns). Exact D needed."""
    var table = path_lengths(g, 0)
    var gappy = 0
    for u in range(g.size()):
        for run in range(2):
            var have = List[Bool](length=g.size() + 2, fill=False)
            if run == 0:
                for w in g.adj[u]:
                    for d in range(g.size()):
                        if table[w][d]:
                            have[d + 1] = True
            else:
                for d in range(g.size()):
                    if table[u][d]:
                        have[d + 1] = True
            var lo = -1
            var hi = -1
            var count = 0
            for d in range(len(have)):
                if have[d]:
                    if lo < 0:
                        lo = d
                    hi = d
                    count += 1
            if count and count != (hi - lo) // 2 + 1:
                gappy += 1
    return (gappy, g.size())


def main() raises:
    check_stay_parity()
    profiles(3)
    profiles(4)
    profiles(5)
    features(4)
    features(5)
    for k in range(3, 6):
        var words = List[String]()
        var built = stationary(k, words)
        ref g = built[0]
        var el = lengths(g)
        var e = el[0].copy()
        var l = el[1].copy()
        var jump = 0
        for v in range(g.size()):
            for w in g.adj[v]:
                if abs(l[v] - l[w]) > jump:
                    jump = abs(l[v] - l[w])
        var rounds = refine_rounds(g, l)
        var both = List[Int]()
        for v in range(g.size()):
            both.append(e[v] * 10000 + l[v])
        var rounds_el = refine_rounds(g, both)
        var gaps = columns(g, e, l)
        print("G" + String(k), "nodes", g.size(), "radius", eccentricity(g),
              "max |dl| on an edge", jump,
              "| refinement: pure in l after", rounds[0], ", in (e,l) after", rounds_el[0], ", stable after", rounds[1],
              "| columns of G" + String(k + 1) + " with a gap in a run:", gaps[0], "of", gaps[1])


def profiles(k: Int) raises:
    """Columns of G_(k+1) over G_k, k = 4, 5: the profile of a column is l(u, d) for every d.
    Counts the orbit classes of G_k, the different profiles, the profiles that differ only
    by where they start, and the changes of level along a column."""
    var wk = List[String]()
    var built = stationary(k, wk)
    ref g = built[0]
    var table = Dict[String, Int]()
    if k == 5:
        with open("lengths/g6-stationary.txt", "r") as f:
            for line in f.read().split("\n"):
                if line and not line.startswith("#"):
                    var p = line.split(" ")
                    table[String(p[0])] = atol(p[1])
    else:
        var wn = List[String]()
        var next = stationary(k + 1, wn)
        ref h = next[0]
        var t = path_lengths(h, 0)
        for v in range(h.size()):
            for d in range(h.size()):
                if t[v][d]:
                    table[wn[v]] = d
    var cls = classes_of(g)
    var ncls = 0
    for c in cls:
        ncls = max(ncls, c + 1)
    var seen = Dict[String, Int]()
    var by_class = Dict[Int, String]()
    var clash = 0
    var moves = 0
    for u in range(g.size()):
        var prof = String("")
        var last = List[Int](length=2, fill=-1)
        for d in range(0, 40):
            var key = wk[u] + "." + String(d)
            if key in table:
                prof += String(d) + ":" + String(table[key]) + " "
                if last[d % 2] >= 0 and last[d % 2] != table[key]:
                    moves += 1
                last[d % 2] = table[key]
        if prof not in seen:
            seen[prof] = 1
        if cls[u] in by_class:
            if by_class[cls[u]] != prof:
                clash += 1
        else:
            by_class[cls[u]] = prof
    print("G" + String(k), "->", "G" + String(k + 1), ":", g.size(), "columns,", ncls, "orbit classes,", len(seen), "different profiles,", clash, "columns whose profile differs from their class,", moves, "level changes inside columns")


def features(k: Int) raises:
    """Which simple features of u in G_k fix its profile in G_(k+1)? A feature fixes it when
    no two columns with equal features have different profiles. G6 comes from the saved table."""
    var wk = List[String]()
    var built = stationary(k, wk)
    ref g = built[0]
    var el = lengths(g)
    var table = Dict[String, Int]()
    if k == 5:
        with open("lengths/g6-stationary.txt", "r") as f:
            for line in f.read().split("\n"):
                if line and not line.startswith("#"):
                    var p = line.split(" ")
                    table[String(p[0])] = atol(p[1])
    else:
        var wn = List[String]()
        var next = stationary(k + 1, wn)
        ref h = next[0]
        var t = path_lengths(h, 0)
        for v in range(h.size()):
            for d in range(h.size()):
                if t[v][d]:
                    table[wn[v]] = d
    var prof = List[String]()
    for u in range(g.size()):
        var text = String("")
        for d in range(0, 40):
            var key = wk[u] + "." + String(d)
            if key in table:
                text += String(d) + ":" + String(table[key]) + " "
        prof.append(text^)
    var cls = classes_of(g)
    for tail in range(1, k + 1):
        var first = Dict[String, String]()
        var bad = 0
        for u in range(g.size()):
            var parts = wk[u].split(".")
            var key = String("")
            for i in range(len(parts) - tail, len(parts)):
                key += String(parts[i]) + "."
            if key in first:
                if first[key] != prof[u]:
                    bad += 1
            else:
                first[key] = prof[u]
        print("  G" + String(k) + ": last", tail, "letters of the word ->", len(first), "values,", bad, "contradictions")
    var names = ["(e)", "(e, l)", "(e, l, degree)", "(e, l, degree, neighbours' (e, l))", "(e, l, degree, neighbours' (e, l), neighbours' degrees)", "orbit"]
    for which in range(6):
        var first = Dict[String, String]()
        var bad = 0
        for u in range(g.size()):
            var key = String(el[0][u])
            if which >= 1:
                key += "," + String(el[1][u])
            if which >= 2:
                key += "," + String(len(g.adj[u]))
            if which >= 3:
                var around = List[String]()
                for w in g.adj[u]:
                    var t = String(el[0][w]) + "/" + String(el[1][w])
                    if which >= 4:
                        t += "/" + String(len(g.adj[w]))
                    around.append(t)
                sort(around)
                for t in around:
                    key += ";" + t
            if which == 5:
                key = String(cls[u])
            if key in first:
                if first[key] != prof[u]:
                    bad += 1
            else:
                first[key] = prof[u]
        print("  G" + String(k) + ": feature", names[which], "->", len(first), "values,", bad, "columns contradict the first column with that value")


def check_stay_parity() raises:
    """The lemma of the note, on every (graph, root) of G1 to G5 of every history, up to isomorphism: the node
    (x, d) of U(G, r) with d of the parity opposite to dist(r, x) exists exactly when d - 1 is in D(x)."""
    from unfolding.graph import unfold
    from unfolding.histories import next_level
    from unfolding.symmetry import vertex_orbits
    var level = List[Graph]()
    level.append(Graph(1))
    var pairs = 0
    var nodes = 0
    for k in range(5):
        if k:
            level = next_level(level)
        for g in level:
            var orbit = vertex_orbits(g)
            for r in orbit:
                var table = path_lengths(g, r)
                var u = unfold(g, r)
                var e = List[Int](length=g.size(), fill=-1)
                for v in range(g.size()):
                    for d in range(g.size()):
                        if table[v][d]:
                            e[v] = d
                            break
                var present = Dict[String, Bool]()
                for i in range(u.graph.size()):
                    present[String(u.vertex[i]) + "," + String(u.depth[i])] = True
                for v in range(g.size()):
                    for d in range(1, g.size() + 2):
                        if (d - e[v]) % 2 == 0:
                            continue
                        var has = (String(v) + "," + String(d)) in present
                        var want = d - 1 < g.size() and table[v][d - 1]
                        if has != want:
                            raise Error("stay-parity lemma fails")
                        nodes += 1
                pairs += 1
    print("stay-parity lemma:", pairs, "(graph, root) pairs,", nodes, "node tests, no exception")
