"""The figure of docs/hardness/edge-rule.md.

Run from research/:

    mojo run -I mojo -I experiments mojo/draw_edge_rule.mojo
"""

from std.random import seed

from edge_band import Prism, Join, longest, odd_vertices
from figures.scene import Scene, INK, ORANGE
from figures.render import save
from unfolding.repeats import Adj, edges


def f(x: Int) -> Float64:
    return Float64(x)


def panel(mut s: Scene, end_level: Int, x0: Float64) raises -> Int:
    """The longest walk from the root to column 0 at end_level, in the prism over
    one edge. Returns the number of edges and loops it leaves out."""
    var low: List[Int] = [0, 1]
    var high: List[Int] = [9, 8]
    var p = Prism([[1], [0]], low.copy(), high.copy())
    var index = List[Int](length=20, fill=-1)
    var column = List[Int]()
    var level = List[Int]()
    for h in range(10):
        for v in range(2):
            if p.has(v, h):
                index[h * 2 + v] = len(level)
                column.append(v)
                level.append(h)
    var g = Adj()
    for _ in range(len(level)):
        g.append(List[Int]())
    for i in range(len(level)):
        for w in range(2):
            var h = level[i] + 1
            if h < 10 and p.has(w, h):
                var k = index[h * 2 + w]
                g[i].append(k)
                g[k].append(i)
    var side = List[Int]()
    for h in level:
        side.append(h % 2)
    var end = index[end_level * 2]
    var want = odd_vertices(g, 0)
    want[end] = not want[end]
    var j = Join(g)
    var least = Int.max
    var removed = List[Bool]()
    for _ in range(3000):
        if j.solve(want, side):
            var cost = j.cost()
            if cost >= 0 and cost < least:
                least = cost
                removed = j.inj.copy()
        j.shuffle()
    if len(g) + edges(g) - least != longest(p, 9, 0, end_level):
        raise Error("the drawn walk is not a longest one")

    var r = 4.5
    var dx = 90.0
    var dy = 44.0

    def px(i: Int) {imm x0, imm dx, imm column} -> Float64:
        return x0 + dx * f(column[i])

    def py(i: Int) {imm dy, imm level} -> Float64:
        return 70.0 + dy * f(level[i])

    s.text(x0 + dx / 2, 46, String("end at level ", end_level, ": leaves out ", least), 13)
    for i in range(len(level)):
        s.circle(px(i), py(i), r, INK, 2.8 if i == 0 or i == end else 1.4)
    s.text(px(0) - 10, py(0) + 4, "r", 13, INK, "end")
    s.text(px(end) - 10, py(end) + 4, "x", 13, INK, "end")
    for e in range(len(j.a)):
        var a = j.a[e]
        var b = j.b[e]
        if level[a] > level[b]:
            var t = a
            a = b
            b = t
        if removed[e]:
            s.edge(px(a), py(a), px(b), py(b), r, ORANGE, 1.6, 6.0, "4 3")
        else:
            s.edge(px(a), py(a), px(b), py(b), r, INK, 1.1, 6.0)
    return least


def main() raises:
    seed(3)
    var s = Scene()
    var near = panel(s, 4, 80)
    var far = panel(s, 6, 300)
    if far - near != 2:
        raise Error("expected the two ends to differ by their distance")
    for h in range(10):
        s.text(30, 74 + 44.0 * f(h), String(h), 12)
    s.text(30, 46, "level", 12)
    s.line(80, 496, 108, 496, INK, 1.1)
    s.text(116, 500, "walked", 12, INK, "start")
    s.line(200, 496, 228, 496, ORANGE, 1.6, "4 3")
    s.text(236, 500, "left out (J)", 12, INK, "start")
    save(s, "figures/edge-rule/band.svg", 440, 514)
