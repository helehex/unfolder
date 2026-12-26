"""Which ingredients does complexity need? Checks the counts and draws the figure.

Each panel removes one ingredient of the rule and keeps the rest; see section 0 of
docs/plan.md. Self-contained apart from the drawing system. Run from research/:

    mojo run -I mojo mojo/draw_picture.mojo
"""

from figures.scene import Scene, INK, ORANGE
from figures.render import save

comptime ALL = 0  # the current rule
comptime NO_STAY = 1
comptime KEPT = 2  # arrows kept
comptime NO_MERGE = 3


struct Graph(Copyable, Movable):
    var succ: List[List[Int]]
    """Where a walk can go, the vertex itself not included."""
    var depth: List[Int]
    var column: List[Int]
    """The vertex of the previous graph that a node lies over."""
    var words: List[List[Int]]
    """Depth words, which give each edge its birth direction."""
    var alive: List[Bool]
    """Whether a path ends at the node."""

    def __init__(out self):
        self.succ = [List[Int]()]
        self.depth = [0]
        self.column = [0]
        self.words = [[0]]
        self.alive = [True]

    def node(mut self, column: Int, depth: Int) -> Int:
        self.succ.append(List[Int]())
        self.column.append(column)
        self.depth.append(depth)
        self.words.append(List[Int]())
        self.alive.append(False)
        return len(self.depth) - 1


def link(mut g: Graph, a: Int, b: Int, both: Bool):
    if b not in g.succ[a]:
        g.succ[a].append(b)
    if both and a not in g.succ[b]:
        g.succ[b].append(a)


def walk(
    g: Graph,
    mode: Int,
    v: Int,
    d: Int,
    here: Int,
    mut used: List[Bool],
    mut index: List[Int],
    mut out: Graph,
):
    """Extend the path that ends at vertex v, which is node `here` of `out`."""
    var n = len(g.depth)
    var ends = g.succ[v].copy()
    if mode != NO_STAY:
        ends.append(v)
    for w in ends:
        var key = (d + 1) * n + w
        var child: Int
        if mode == NO_MERGE:
            child = out.node(w, d + 1)
        else:
            if index[key] < 0:
                index[key] = out.node(w, d + 1)
            child = index[key]
        link(out, here, child, mode != KEPT)
        if not used[w]:
            out.alive[child] = True
            used[w] = True
            walk(g, mode, w, d + 1, child, used, index, out)
            used[w] = False


def unfold(g: Graph, root: Int, mode: Int) -> Graph:
    var n = len(g.depth)
    var out = Graph()
    out.column = [root]
    var index = List[Int](length=(n + 2) * n, fill=-1)
    index[root] = 0
    var used = List[Bool](length=n, fill=False)
    used[root] = True
    walk(g, mode, root, 0, 0, used, index, out)
    for v in range(len(out.depth)):
        var word = g.words[out.column[v]].copy()
        word.append(out.depth[v])
        out.words[v] = word^
    return in_colex_order(out)


def in_colex_order(g: Graph) -> Graph:
    """Number the nodes by depth, then by column, so the next columns come in colex order."""
    var n = len(g.depth)
    var new = List[Int](length=n, fill=0)
    var old = List[Int](length=n, fill=0)
    for v in range(n):
        for u in range(n):
            var du = g.depth[u]
            var dv = g.depth[v]
            if du < dv or (du == dv and (g.column[u] < g.column[v] or (g.column[u] == g.column[v] and u < v))):
                new[v] += 1
        old[new[v]] = v
    var out = Graph()
    out.succ = List[List[Int]]()
    out.depth = List[Int]()
    out.column = List[Int]()
    out.words = List[List[Int]]()
    out.alive = List[Bool]()
    for i in range(n):
        out.alive.append(g.alive[old[i]])
        out.words.append(g.words[old[i]].copy())
        out.depth.append(g.depth[old[i]])
        out.column.append(g.column[old[i]])
        var row = List[Int]()
        for w in g.succ[old[i]]:
            row.append(new[w])
        out.succ.append(row^)
    return out^


def edges(g: Graph, kept: Bool) -> Int:
    var total = 0
    for row in g.succ:
        total += len(row)
    return total if kept else total // 2


def sizes(mode: Int, steps: Int) -> List[Int]:
    var g = Graph()
    var out: List[Int] = [1]
    for _ in range(steps):
        g = unfold(g, 0, mode)
        out.append(len(g.depth))
    return out^


def all_walks_count(k: Int, radius: Int) -> Int:
    """Nodes within `radius` of the origin of G_k when walks never stop.

    With stays, a walk reaches u at every length from dist(u) on, so (v, d) is a
    node exactly when d >= dist(v): words 0 = d_1 <= d_2 <= ... <= d_k.
    """
    var last: List[Int] = [0]
    for _ in range(k - 1):
        var next = List[Int]()
        for e in last:
            for d in range(e, radius + 1):
                next.append(d)
        last = next^
    return len(last)


def binomial(n: Int, k: Int) -> Int:
    var r = 1
    for i in range(1, k + 1):
        r = r * (n - k + i) // i
    return r


def one_edge() -> Graph:
    """Two joined vertices, the smallest start that needs no pause."""
    var g = Graph()
    g.succ = [[1], [0]]
    g.depth = [0, 0]
    g.column = [0, 1]
    g.words = [[0], [1]]
    g.alive = [True, True]
    return g^


def check() raises:
    var no_pause: List[Int] = [2, 3, 5, 8, 18, 91]
    var h = one_edge()
    for k in range(1, 6):
        h = unfold(h, 0, NO_STAY)
        if len(h.depth) != no_pause[k]:
            raise Error("no pause, from one edge: wrong size")
    var current = sizes(ALL, 4)
    if current[3] != 12 or current[4] != 59:
        raise Error("current rule: wrong sizes")
    for k in range(6):
        if sizes(NO_STAY, k)[k] != 1:
            raise Error("no stays: something happened")
        if sizes(KEPT, k)[k] != 2**k:
            raise Error("arrows kept: not 2^(k-1)")
    # No merging: (3^(k-1) + 1) / 2 nodes and a tree, for every choice of roots.
    var level: List[Graph] = [Graph()]
    var histories = 0
    for k in range(1, 5):
        var next = List[Graph]()
        for g in level:
            for r in range(len(g.depth)):
                var h = unfold(g, r, NO_MERGE)
                histories += 1
                if len(h.depth) != (3**k + 1) // 2 or edges(h, False) != len(h.depth) - 1:
                    raise Error("no merging: wrong size or not a tree")
                next.append(h^)
        level = next^
    for k in range(1, 7):
        for radius in range(9):
            if all_walks_count(k, radius) != binomial(radius + k - 1, k - 1):
                raise Error("all walks: not the simplex numbers")
    print("checked: no stays, arrows kept, no merging (", histories, "histories ), all walks")


def before(a: List[Int], b: List[Int]) -> Bool:
    for i in range(len(a)):
        if a[i] != b[i]:
            return a[i] < b[i]
    return False


def draw_graph(mut s: Scene, g: Graph, x0: Float64, y0: Float64, dx: Float64, kept: Bool):
    var n = len(g.depth)
    var x = List[Float64]()
    var y = List[Float64]()
    var width = 0
    for c in g.column:
        width = max(width, c + 1)
    for v in range(n):
        # Without merging several walks share a (vertex, depth): put them side by side.
        var same = 0
        var before = 0
        for u in range(n):
            if g.column[u] == g.column[v] and g.depth[u] == g.depth[v]:
                same += 1
                before += Int(u < v)
        var shift = (Float64(before) - Float64(same - 1) / 2) * 18.0
        x.append(x0 + (Float64(g.column[v]) - Float64(width - 1) / 2) * dx + shift)
        y.append(y0 + 52.0 * Float64(g.depth[v]))
    var earlier = List[Int](length=n, fill=0)
    for a in range(n):
        for b in g.succ[a]:
            if g.depth[b] == g.depth[a] + 1:
                earlier[b] += 1
    for a in range(n):
        for b in g.succ[a]:
            if g.depth[b] == g.depth[a] + 1:
                var merged = earlier[b] > 1
                # Arrows kept are the edges themselves; forgotten, birth arrows.
                var t = a
                var h = b
                if not kept and before(g.words[b], g.words[a]):
                    t, h = b, a
                s.edge(x[t], y[t], x[h], y[h], 5.0, ORANGE if merged else INK, 1.6 if merged else 1.1, 7.0)
    for v in range(n):
        s.circle(x[v], y[v], 5.0, ORANGE if earlier[v] > 1 else INK, 2.8 if v == 0 else 1.2, "", not g.alive[v])


def heading(mut s: Scene, cx: Float64, y: Float64, title: String, shown: String):
    s.text(cx, y, title, 14, INK, "middle", True)
    s.text(cx, y + 18, shown, 12)


def draw() raises:
    var s = Scene()
    s.text(20, 26, "A pause starts the growth; three ingredients sustain it", 16, INK, "start", True)

    # What starts it.
    s.text(20, 56, "To start: a pause, or else an edge", 13, ORANGE, "start", True)
    var top: List[Float64] = [120.0, 350.0, 580.0]
    heading(s, top[0], 80, "the current rule", "G4 from a vertex: 12 nodes")
    heading(s, top[1], 80, "no pause, from a vertex", "G4: 1 node")
    heading(s, top[2], 80, "no pause, from an edge", "G4: 8 nodes")
    var current = Graph()
    var alone = Graph()
    var edge = one_edge()
    for _ in range(3):
        current = unfold(current, 0, ALL)
        alone = unfold(alone, 0, NO_STAY)
        edge = unfold(edge, 0, NO_STAY)
    draw_graph(s, current, top[0], 122, 34, False)
    draw_graph(s, alone, top[1], 122, 34, False)
    draw_graph(s, edge, top[2], 122, 40, False)
    s.text(top[0], 356, "doubly exponential", 13, ORANGE)
    s.text(top[1], 356, "nothing happens", 13)
    s.text(top[2], 356, "still doubly exponential", 13, ORANGE)
    s.text(top[2], 374, "2, 3, 5, 8, 18, 91, ...", 12)

    # What keeps it going: remove one and it is tame.
    s.line(20, 396, 680, 396, INK, 0.8, "", 0.45)
    s.text(20, 420, "To sustain: a way back, a meeting and a memory", 13, ORANGE, "start", True)
    heading(s, top[0], 444, "no way back", "arrows kept, G4: 8 nodes")
    heading(s, top[1], 444, "no meeting", "no merging, G4: 14 nodes")
    heading(s, top[2], 444, "no memory", "G3, first 5 depths")
    var kept = Graph()
    var tree = Graph()
    for _ in range(3):
        kept = unfold(kept, 0, KEPT)
        tree = unfold(tree, 0, NO_MERGE)
    draw_graph(s, kept, top[0], 486, 34, True)
    draw_graph(s, tree, top[1], 486, 44, False)

    # All walks: G3 is {(d2, d3) : d2 <= d3}; an edge changes d3 by one, d2 by at most one.
    var x0 = top[2] - 64.0
    for a in range(5):
        for b in range(a, 5):
            for c in range(a - 1, a + 2):
                if c >= 0 and b + 1 < 5 and c <= b + 1:
                    var xa = x0 + 32.0 * Float64(a)
                    var ya = 486.0 + 52.0 * Float64(b)
                    var xc = x0 + 32.0 * Float64(c)
                    var yc = 486.0 + 52.0 * Float64(b + 1)
                    # The word (0, c, b+1) is born before (0, a, b) when c < a.
                    if c < a:
                        s.edge(xc, yc, xa, ya, 5.0, INK, 1.0, 6.0)
                    else:
                        s.edge(xa, ya, xc, yc, 5.0, INK, 1.0, 6.0)
    for a in range(5):
        for b in range(a, 5):
            s.circle(x0 + 32.0 * Float64(a), 486.0 + 52.0 * Float64(b), 5.0, INK, 2.8 if b == 0 else 1.2)
    s.text(top[0], 722, "at most doubles", 13)
    s.text(top[1], 722, "trees of (3^(k−1)+1)/2", 13)
    s.text(top[2], 722, "infinite, but a lattice", 13)

    s.text(20, 756, "Depth runs down. Columns are the previous graph's vertices (colex). Orange: two walks merged into one node.", 12, INK, "start")
    s.text(20, 773, "Arrows are birth arrows, except where arrows are kept: there they are the edges. See docs/ingredients.md.", 12, INK, "start")
    s.dead_key(20, 794, "dashed: dead, no path ends there (with all walks allowed, none is)", 12)
    save(s, "figures/plan/ingredients.svg", 700, 808)


def main() raises:
    check()
    draw()
