"""Draws the figure of docs/walks/join.md: the roots along one path fill a gap.

    mojo run -I mojo mojo/draw_join.mojo

The path is the seven-step way from b to t in G6 of 0^w (docs/paths/gaps.md).
"""

from figures.scene import Scene, INK, BLUE, ORANGE
from figures.render import save
from unfolding.history import history


def f(x: Int) -> Float64:
    return Float64(x)


def main() raises:
    var roots: List[String] = ["0", "00", "000", "0000", "00000"]
    var h = history(roots)
    ref g5 = h[4]
    ref g6 = h[5]
    # b, seven steps round, t: (vertex of G5, depth)
    var names: List[String] = ["01233", "01222", "01233", "01224", "01235", "01236", "01235", "01224"]
    var depths = [23, 22, 21, 20, 21, 22, 23, 24]
    var path = List[Int]()
    for k in range(8):
        var v = g5.find(names[k])
        for i in range(g6.size()):
            if g6.column[i] == v and g6.depth[i] == depths[k]:
                path.append(i)
        if len(path) != k + 1:
            raise Error("no such node")

    def born(u: Int, v: Int) {imm g6} -> Int:
        """1 if the edge is born from u to v, -1 from v to u."""
        for e in range(len(g6.tail)):
            if g6.tail[e] == u and g6.head[e] == v:
                return 1
            if g6.tail[e] == v and g6.head[e] == u:
                return -1
        return 0

    # A walk from x_i starts one tick after x_i and takes 7 - i steps to t.
    # The origin of G6 is at time 5.
    var start = 5
    var arrives = List[Int]()
    for i in range(8):
        arrives.append(start + depths[i] + 1 + (7 - i))
    var expected = [36, 34, 32, 30, 30, 30, 30, 30]
    for i in range(8):
        if arrives[i] != expected[i]:
            raise Error("arrival times changed")

    var s = Scene()

    def x(i: Int) -> Float64:
        return 150 + 92 * f(i)

    def y(i: Int) {imm depths} -> Float64:
        return 100 + 62 * f(depths[i] - 20)

    s.text(20, 26, "One path of G6, from b to t: a walk may start at any node on it.", 15, INK, "start", True)
    for d in range(5):
        var row = 100 + 62 * f(d)
        s.line(110, row, x(7) + 30, row, INK, 0.4, "1 5", 0.35)
        s.text(20, row + 4, String("time ", start + 20 + d), 12, INK, "start")

    for k in range(7):
        var way = born(path[k], path[k + 1])
        if way == 0:
            raise Error("the path is not there")
        var a = k if way == 1 else k + 1
        var b = k + 1 if way == 1 else k
        s.edge(x(a), y(a), x(b), y(b), 7, BLUE, 1.8, 8)
    var way = born(path[0], path[7])
    if way == 0:
        raise Error("b and t are not joined")
    var a = 0 if way == 1 else 7
    s.edge(x(a), y(a), x(7 - a), y(7 - a), 7, ORANGE, 2.2, 9)

    var table = 100 + 62 * f(4) + 62
    s.text(20, table, "start at", 12, INK, "start")
    s.text(20, table + 26, "reach t at time", 12, INK, "start")
    var labels: List[String] = ["b", "x1", "x2", "x3", "x4", "x5", "x6", "t"]
    for i in range(8):
        var first = i < 4
        s.circle(x(i), y(i), 7, ORANGE if i == 0 or i == 7 else BLUE, 1.8, "", not g6.alive[path[i]])
        s.text(x(i), table, labels[i], 12, INK)
        s.text(x(i), table + 26, String(arrives[i]), 15 if first else 12, BLUE if first else INK, "middle", first)

    s.text(20, table + 56, "From b, a path to t has 1 step (orange) or 7 (blue), never 3 or 5: no path from b reaches t at 32 or 34.", 12, INK, "start")
    s.text(20, table + 74, "Starting one node along changes the arrival time by 0 or 2, never more: 32 and 34 are filled.", 12, INK, "start")
    s.text(20, table + 92, "Arrows are birth arrows.", 12, INK, "start")
    s.dead_key(230, table + 92, "dashed node: dead, only lassos end there", 12)
    save(s, "figures/join/every-other-time.svg", 880, Int(table + 112))
