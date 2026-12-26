"""Figures of docs/shortcut.md.

Run from research/: mojo run -I mojo mojo/draw_shortcut.mojo
"""

from unfolding.graph import Graph, unfold, path_lengths
from figures.scene import Scene, num, INK, ORANGE, BLUE, GREEN
from figures.render import save


def f(x: Int) -> Float64:
    return Float64(x)


def reduction() raises:
    """G with a Hamiltonian path r -> t, the pendant vertex t', and the node
    (t', n+1) at the end of the lifted path."""
    var s = Scene()
    # Left: G' = G + t'. Vertices 0 .. 4 on a row, chord 0-2 above, t' = 5 at the end.
    var gx = List[Float64]()
    var gy = List[Float64]()
    for i in range(6):
        gx.append(50.0 + 52.0 * f(i))
        gy.append(120.0)
    var edges: List[List[Int]] = [[0, 1], [1, 2], [2, 3], [3, 4], [4, 5], [1, 3]]
    s.text(30, 28, "G' = G + pendant t'", 14, INK, "start", True)
    s.text(30, 46, "G is the graph K; r = 0, t = 4, n = 5 vertices", 12, INK, "start")
    for e in edges:
        var a = e[0]
        var b = e[1]
        var arc = (a == 1 and b == 3)
        if arc:
            s.path(
                "M" + num(gx[a]) + " " + num(gy[a] - 17) + "Q" + num((gx[a] + gx[b]) / 2) + " " + num(gy[a] - 70) + " " + num(gx[b]) + " " + num(gy[b] - 17),
                INK,
                1.4,
            )
        else:
            var hot = b <= 5 and a >= 0 and b == a + 1
            s.edge(gx[a], gy[a], gx[b], gy[b], 17, ORANGE if hot else INK, 2.4 if hot else 1.4, 0)
    for i in range(6):
        s.circle(gx[i], gy[i], 17, ORANGE if i < 5 else BLUE, 2.0)
        s.text(gx[i], gy[i] + 4, String(i) if i < 5 else "t'", 13)
    s.text(gx[0], gy[0] + 38, "r", 12)
    s.text(gx[4], gy[4] + 38, "t", 12)
    s.text(30, 190, "orange: a Hamiltonian path r -> t, then the step to t'", 12, ORANGE, "start")

    # Right: the lifted path in U(G', r). Column = vertex, row = depth.
    var x0 = 420.0
    var y0 = 62.0
    s.text(x0 - 20, 28, "U(G', r): the lifted path, one node per depth", 14, INK, "start", True)
    for d in range(6):
        s.text(x0 - 36, y0 + 34.0 * f(d) + 4, String(d), 12)
    s.text(x0 - 36, y0 + 34.0 * 6 + 4, "6", 12, BLUE)
    s.text(x0 - 60, y0 + 34.0 * 3, "depth", 12, INK, "middle")
    for d in range(5):
        var xa = x0 + 40.0 * f(d)
        var ya = y0 + 34.0 * f(d)
        var xb = x0 + 40.0 * f(d + 1)
        var yb = y0 + 34.0 * f(d + 1)
        s.edge(xa, ya, xb, yb, 11, ORANGE, 2.4, 8)
    for d in range(6):
        s.circle(x0 + 40.0 * f(d), y0 + 34.0 * f(d), 11, ORANGE if d < 5 else BLUE, 2.0)
    s.circle(x0 + 40.0 * 5, y0 + 34.0 * 5, 11, ORANGE, 2.0)
    s.circle(x0 + 40.0 * 5, y0 + 34.0 * 5, 11, ORANGE, 2.0)
    s.text(x0 + 40.0 * 5 + 20, y0 + 34.0 * 5 + 4, "(t', 6) is a node", 12, BLUE, "start")
    s.text(x0 + 40.0 * 5 + 20, y0 + 34.0 * 5 + 20, "iff K has a Hamiltonian path", 12, BLUE, "start")
    s.text(x0 - 20, y0 + 34.0 * 6 + 40, "arrows: birth direction (depth increases)", 12, INK, "start")
    save(s, "figures/shortcut/reduction.svg", 900, 330)


def cost() raises:
    """What the naive method pays, on a log scale: nodes, paths, width."""
    var s = Scene()
    var names = ["G3", "G4", "G5", "G6"]
    var nodes = [0.70, 1.08, 1.77, 3.08]
    var paths = [0.70, 1.51, 5.74, 22.0]
    var width = [0.0, 0.30, 0.60, 1.67]
    s.text(30, 26, "log10 of: nodes, self-avoiding paths from the origin, treewidth bound", 14, INK, "start", True)
    var x0 = 70.0
    var yb = 300.0
    var scale = 10.0
    s.line(x0, yb, x0 + 420, yb, INK, 1.2)
    s.line(x0, yb, x0, yb - 23 * scale, INK, 1.2)
    for t in range(0, 24, 5):
        s.text(x0 - 8, yb - f(t) * scale + 4, String(t), 12, INK, "end")
        s.line(x0, yb - f(t) * scale, x0 + 420, yb - f(t) * scale, INK, 0.6, "", 0.45)
    for i in range(4):
        var cx = x0 + 60.0 + 100.0 * f(i)
        s.text(cx, yb + 20, names[i], 13)
        s.circle(cx - 20, yb - nodes[i] * scale, 5, BLUE, 2.0)
        s.circle(cx, yb - paths[i] * scale, 5, ORANGE, 2.0)
        s.circle(cx + 20, yb - width[i] * scale, 5, GREEN, 2.0)
    s.circle(x0 + 20, 44, 5, BLUE, 2.0)
    s.text(x0 + 32, 48, "nodes", 12, INK, "start")
    s.circle(x0 + 100, 44, 5, ORANGE, 2.0)
    s.text(x0 + 112, 48, "paths (G6: Knuth estimate)", 12, INK, "start")
    s.circle(x0 + 290, 44, 5, GREEN, 2.0)
    s.text(x0 + 302, 48, "width (greedy bound)", 12, INK, "start")
    save(s, "figures/shortcut/cost.svg", 520, 340)


def zones() raises:
    """Distance e and longest path l of every node of G5 (history 0^w, root = origin)."""
    var g = Graph(1)
    for _ in range(3):
        g = unfold(g, 0).graph.copy()
    var u = unfold(g, 0)
    var lengths = path_lengths(u.graph, 0)
    var s = Scene()
    var x0 = 70.0
    var yb = 330.0
    var sc = 11.0
    s.text(30, 26, "G5 of 0^w: distance e (the last letter) and longest path l of each node", 14, INK, "start", True)
    s.line(x0, yb, x0 + 14 * sc * 1.4, yb, INK, 1.2)
    s.line(x0, yb, x0, yb - 25 * sc, INK, 1.2)
    # l = e and l = 2e - 2
    s.line(x0, yb, x0 + 12 * sc * 1.4, yb - 12 * sc, INK, 1.0, "4 4")
    s.line(x0 + 1 * sc * 1.4, yb, x0 + 13 * sc * 1.4, yb - 24 * sc, ORANGE, 1.6)
    s.text(x0 + 13 * sc * 1.4 + 6, yb - 24 * sc + 4, "l = 2e - 2", 12, ORANGE, "start")
    s.text(x0 + 12 * sc * 1.4 + 6, yb - 12 * sc + 4, "l = e", 12, INK, "start")
    for t in range(0, 25, 5):
        s.text(x0 - 8, yb - f(t) * sc + 4, String(t), 12, INK, "end")
    for t in range(0, 14, 2):
        s.text(x0 + f(t) * sc * 1.4, yb + 18, String(t), 12)
    s.text(x0 + 7 * sc * 1.4, yb + 38, "e: distance from the origin, the last letter of the word", 12)
    for v in range(u.graph.size()):
        var l = -1
        for d in range(u.graph.size()):
            if lengths[v][d]:
                l = d
        s.circle(x0 + f(u.depth[v]) * sc * 1.4, yb - f(l) * sc, 3.2, BLUE, 1.6)
    save(s, "figures/shortcut/zones.svg", 640, 400)


def main() raises:
    reduction()
    cost()
    zones()
