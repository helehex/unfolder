"""The figures of docs/gap-origin.md.

Run from research/: mojo run -I mojo mojo/draw_origin.mojo

The graphs here are not from a history, so their edges are plain: there is no
birth order to draw. Columns are the vertices of G, placed to keep the two
squares apart, not in colex order.
"""

from figures.scene import Scene, NODE, INK, ORANGE, BLUE
from figures.render import save
from unfolding.graph import Graph, Unfolding, unfold


def f(x: Int) -> Float64:
    return Float64(x)


def graph(n: Int, ends: List[Int]) -> Graph:
    var g = Graph(n)
    for e in range(len(ends) // 2):
        g.add_edge(ends[2 * e], ends[2 * e + 1])
    return g^


def node_of(u: Unfolding, vertex: Int, depth: Int) raises -> Int:
    for i in range(u.graph.size()):
        if u.vertex[i] == vertex and u.depth[i] == depth:
            return i
    raise Error("no such node")


def walk(u: Unfolding, pairs: List[Int]) raises -> List[Int]:
    """The path through the given (vertex, depth) pairs, checked to be one."""
    var out = List[Int]()
    for k in range(len(pairs) // 2):
        var i = node_of(u, pairs[2 * k], pairs[2 * k + 1])
        if len(out) > 0 and not u.graph.has_edge(out[len(out) - 1], i):
            raise Error("not an edge")
        if i in out:
            raise Error("not a path")
        out.append(i)
    return out^


def lengths(g: Graph, v: Int, t: Int, d: Int, mut used: List[Bool], mut seen: List[Int]):
    if v == t:
        if d not in seen:
            seen.append(d)
        return
    used[v] = True
    for w in g.adj[v]:
        if not used[w]:
            lengths(g, w, t, d + 1, used, seen)
    used[v] = False


def on(path: List[Int], a: Int, b: Int) -> Bool:
    for k in range(len(path) - 1):
        if (path[k] == a and path[k + 1] == b) or (path[k] == b and path[k + 1] == a):
            return True
    return False


def bowtie() raises:
    """Two squares sharing the root: (0, 2) is reached in 4 and 8 steps, not 6."""
    var ends: List[Int] = [0, 1, 1, 2, 2, 3, 3, 0, 0, 4, 4, 5, 5, 6, 6, 0]
    var g = graph(7, ends)
    var u = unfold(g, 0)
    var target = node_of(u, 0, 2)
    var used = List[Bool](length=u.graph.size(), fill=False)
    var seen = List[Int]()
    lengths(u.graph, node_of(u, 0, 0), target, 0, used, seen)
    sort(seen)
    var want: List[Int] = [2, 4, 8, 10, 12]
    if len(seen) != len(want):
        raise Error("lengths are not as the figure says")
    for i in range(len(want)):
        if seen[i] != want[i]:
            raise Error("lengths are not as the figure says")

    var four = walk(u, [0, 0, 1, 1, 2, 2, 3, 1, 0, 2])
    var eight = walk(u, [0, 0, 4, 1, 5, 2, 6, 3, 0, 4, 1, 3, 2, 2, 3, 1, 0, 2])

    var s = Scene()
    var column: List[Int] = [3, 0, 1, 2, 4, 5, 6]

    var gx: List[Float64] = [110.0, 70.0, 30.0, 70.0, 150.0, 190.0, 150.0]
    var gy: List[Float64] = [180.0, 140.0, 180.0, 220.0, 140.0, 180.0, 220.0]
    for e in range(8):
        s.edge(gx[ends[2 * e]], gy[ends[2 * e]], gx[ends[2 * e + 1]], gy[ends[2 * e + 1]], NODE, INK, 1.4, 0)
    for v in range(7):
        s.circle(gx[v], gy[v], NODE, INK, 1.4)
        s.label(gx[v], gy[v], String(v))
    s.circle(gx[0], gy[0], NODE + 4, ORANGE, 2.4)
    s.text(110, 108, "G: two squares, root 0", 13)
    s.text(110, 254, "gap-free from the root", 12)

    def x(i: Int) {imm u, imm column} -> Float64:
        return 300 + 70 * f(column[u.vertex[i]])

    def y(i: Int) {imm u} -> Float64:
        return 66 + 58 * f(u.depth[i])

    for a in range(u.graph.size()):
        for b in u.graph.adj[a]:
            if a < b:
                var color = INK
                var width = 1.0
                var opacity = 0.45
                if on(eight, a, b):
                    color = BLUE
                    width = 2.4
                    opacity = 1.0
                if on(four, a, b):
                    color = ORANGE
                    width = 2.4
                    opacity = 1.0
                s.edge(x(a), y(a), x(b), y(b), 6, color, width, 0, "", opacity)
    for i in range(u.graph.size()):
        s.circle(x(i), y(i), 6, INK, 1.2)
    s.circle(x(target), y(target), 10, ORANGE, 2.4)
    s.circle(x(node_of(u, 0, 0)), y(node_of(u, 0, 0)), 10, ORANGE, 2.4)

    for v in range(7):
        s.text(300 + 70 * f(column[v]), 28, String(v), 13)
    s.text(262, 28, "vertex", 12, INK, "end")
    var deepest = 0
    for i in range(u.graph.size()):
        deepest = max(deepest, u.depth[i])
    for d in range(deepest + 1):
        s.text(262, 70 + 58 * f(d), "depth " + String(d), 12, INK, "end")
    var below = 66 + 58 * f(deepest) + 36
    s.text(400, below, "from (0,0) to (0,2): 4 steps (orange) stay in one square,", 13)
    s.text(400, below + 20, "8 steps (blue) cross both. Nothing takes 6.", 13)
    save(s, "figures/origin/bowtie.svg", 760, Int(below) + 34)


def hub() raises:
    """The top of U(domino, 1): every pair of neighbours of the origin meets at (1, 2)."""
    var g = graph(6, [0, 1, 1, 2, 3, 4, 4, 5, 0, 3, 1, 4, 2, 5])
    var u = unfold(g, 1)
    var origin = node_of(u, 1, 0)
    var top = node_of(u, 1, 2)
    var leaf = node_of(u, 1, 1)
    var near = List[Int]()
    for w in u.graph.adj[origin]:
        if w != leaf:
            if not u.graph.has_edge(w, top):
                raise Error("a neighbour of the origin misses (r, 2)")
            near.append(w)
    if len(u.graph.adj[leaf]) != 1:
        raise Error("(r, 1) is not a leaf")

    var s = Scene()
    var px: List[Float64] = [260.0, 110.0, 260.0, 410.0, 380.0]
    var py: List[Float64] = [50.0, 140.0, 230.0, 140.0, 70.0]
    # origin, three neighbours, (r, 2), and the stay leaf
    var mx: List[Float64] = [110.0, 260.0, 410.0]
    for k in range(3):
        s.edge(260, 50, mx[k], 140, NODE, ORANGE, 2.2, 0)
        s.edge(mx[k], 140, 260, 230, NODE, ORANGE, 2.2, 0)
    s.edge(260, 50, 390, 50, NODE, INK, 1.4, 0)
    var names = ["(r,0)", "(x,1)", "(r,2)", "(y,1)", "(z,1)", "(r,1)"]
    var at: List[Float64] = [260.0, 50.0, 110.0, 140.0, 260.0, 230.0, 410.0, 140.0, 260.0, 140.0, 390.0, 50.0]
    for k in range(6):
        s.circle(at[2 * k], at[2 * k + 1], NODE, INK, 1.4)
    s.text(232, 46, "origin (r,0)", 13, INK, "end")
    s.text(232, 250, "(r,2)", 13, INK, "end")
    s.text(90, 144, "(x,1)", 13, INK, "end")
    s.text(280, 144, "(y,1)", 13, INK, "start")
    s.text(430, 144, "(z,1)", 13, INK, "start")
    s.text(390, 30, "(r,1), a leaf", 13)
    s.text(260, 284, "Every unfolding: the neighbours of the origin all meet again at (r,2).", 13)
    s.text(260, 304, "With two or more, each edge there is on a square, and the origin splits nothing.", 13)
    if len(near) != 3:
        raise Error("the domino root has three neighbours")
    save(s, "figures/origin/hub.svg", 520, 320)


def main() raises:
    bowtie()
    hub()
