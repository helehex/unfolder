"""Unfoldings with other clocks along 0^w (docs/other-rules/clocks.md).

    mojo run -I mojo mojo/draw_clocks.mojo

The history starts from one vertex and unfolds about the start of the longest
lasso each time. Columns are the vertices of the previous graph.
"""

from std.math import log2

from figures.scene import Scene, INK, ORANGE
from figures.render import save
from unfolding.graph import Graph
from unfolding.timed import (
    unfold_by, Timed, STEPS, FRACTION, ENDS, LEFT, BOTH, CYCLE,
)


struct Step(Movable):
    """One graph of a history, with what drawing it needs."""

    var u: Timed
    var time: List[Float64]
    """Each node's reading as a number."""
    var born: List[List[Float64]]
    """One per unfolding, to tell which end of an edge was born first."""

    def __init__(out self, var u: Timed, born: List[List[Float64]]):
        var time = List[Float64]()
        var words = List[List[Float64]]()
        for i in range(u.graph.size()):
            var t = u.clock[i].copy()
            var x = Float64(t.a)
            if t.b:
                x /= Float64(t.b)
            time.append(x)
            var word = born[u.vertex[i]].copy()
            word.append(x)
            words.append(word^)
        self.u = u^
        self.time = time^
        self.born = words^


def history(rule: Int, graphs: Int, period: Int = 2) raises -> List[Step]:
    """G2 .. G(graphs)."""
    var out = List[Step]()
    var g = Graph(1)
    var r = 0
    var born: List[List[Float64]] = [List[Float64]()]
    for _ in range(graphs - 1):
        var step = Step(unfold_by(rule, g, r, period), born)
        g = step.u.graph.copy()
        r = step.u.root
        born = step.born.copy()
        out.append(step^)
    return out^


def before(a: List[Float64], b: List[Float64]) -> Bool:
    """The first entry that differs is smaller in a."""
    for i in range(len(a)):
        if a[i] != b[i]:
            return a[i] < b[i]
    return False


def passes_through(
    x: List[Float64], y: List[Float64], a: Int, b: Int, r: Float64
) -> Bool:
    """The straight edge a - b would cross a node it does not join."""
    var dx = x[b] - x[a]
    var dy = y[b] - y[a]
    for i in range(len(x)):
        if i == a or i == b:
            continue
        var t = ((x[i] - x[a]) * dx + (y[i] - y[a]) * dy) / (dx * dx + dy * dy)
        t = max(0.0, min(1.0, t))
        var ex = x[a] + t * dx - x[i]
        var ey = y[a] + t * dy - y[i]
        if ex * ex + ey * ey < 4 * r * r:
            return True
    return False


def curve(
    mut s: Scene, ax: Float64, ay: Float64, cx: Float64, cy: Float64,
    bx: Float64, by: Float64, r: Float64, color: String,
):
    """An arrow from node to node, rim to rim, bent towards (cx, cy)."""
    var n = ((cx - ax) * (cx - ax) + (cy - ay) * (cy - ay)) ** 0.5
    var m = ((bx - cx) * (bx - cx) + (by - cy) * (by - cy)) ** 0.5
    var ux = (bx - cx) / m
    var uy = (by - cy) / m
    var ex = bx - r * ux
    var ey = by - r * uy
    s.path(
        String("M", ax + r * (cx - ax) / n, " ", ay + r * (cy - ay) / n, " Q", cx, " ", cy, " ", ex, " ", ey),
        color, 1.0,
    )
    s.head(ex, ey, ux, uy, color, 8.0)


def panel(
    mut s: Scene, step: Step, left: Float64, column: Float64, top: Float64,
    tall: Float64, r: Float64,
):
    """One graph, its first column at x = left and times 0 .. 1 over `tall`."""
    var x = List[Float64]()
    var y = List[Float64]()
    for i in range(step.u.graph.size()):
        x.append(left + column * Float64(step.u.vertex[i]))
        y.append(top + tall * step.time[i])
    for a in range(step.u.graph.size()):
        for b in step.u.graph.adj[a]:
            if not before(step.born[a], step.born[b]):
                continue
            var mx = (x[a] + x[b]) / 2
            var my = (y[a] + y[b]) / 2
            if step.u.vertex[a] == step.u.vertex[b]:
                # A stay: bowed to the left, wider the longer it lasts.
                var bow = column * (0.2 + 0.6 * (y[b] - y[a]) / tall)
                curve(s, x[a], y[a], x[a] - bow, my, x[b], y[b], r, ORANGE)
            elif passes_through(x, y, a, b, r):
                curve(s, x[a], y[a], mx + 30, my - 30, x[b], y[b], r, INK)
            else:
                s.edge(x[a], y[a], x[b], y[b], r, INK, 1.0)
    for i in range(step.u.graph.size()):
        s.circle(x[i], y[i], r, INK, 1.2, "", not step.u.alive[i])


def small(steps: List[Step], path: String) raises:
    """G2, G3 and G4, nodes named by their columns and the time axis."""
    var top = 100.0
    var tall = 660.0
    var column = 130.0
    var s = Scene()
    s.text(20, 26, "Every lasso takes one unit of time: G2, G3, G4 of the history 0^ω", 16, INK, "start", True)
    var times: List[Float64] = [0.0, 0.25, 1.0 / 3, 0.5, 2.0 / 3, 0.75, 1.0]
    var marks: List[String] = ["t = 0", "1/4", "1/3", "1/2", "2/3", "3/4", "t = 1"]
    var lefts: List[Float64] = [110.0, 260.0, 540.0]
    var right = lefts[2] + 3 * column + 40
    for i in range(len(times)):
        var y = top + tall * times[i]
        s.line(66, y, right, y, INK, 0.4, "1 5", 0.35)
        s.text(20, y + 4, marks[i], 12, INK, "start")
    var columns: List[List[String]] = [
        ["[]"], ["[0]", "[1]"], ["[0, 0]", "[1, 1/2]", "[0, 1]", "[1, 1]"]
    ]
    var sizes: List[String] = ["G2: 2 nodes", "G3: 4 nodes", "G4: 14 nodes"]
    for k in range(3):
        var middle = lefts[k] + column * Float64(len(columns[k]) - 1) / 2
        s.text(middle, 56, sizes[k], 13)
        for c in range(len(columns[k])):
            s.text(lefts[k] + column * Float64(c), 76, columns[k][c], 12)
        panel(s, steps[k], lefts[k], column, top, tall, 5.0)
    var foot = top + tall + 40
    s.text(20, foot, "A column is a vertex of the previous graph. Down is the time within this unfolding.", 13, INK, "start")
    s.line(20, foot + 16, 46, foot + 16, ORANGE, 1.2)
    s.text(54, foot + 20, "a stay (bowed to miss the nodes between)", 13, INK, "start")
    s.line(330, foot + 16, 356, foot + 16, INK, 1.2)
    s.text(364, foot + 20, "a step to another vertex", 13, INK, "start")
    s.dead_key(20, foot + 40, "time 1: only lassos end there")
    s.text(20, foot + 60, "Arrows point at birth.", 13, INK, "start")
    save(s, path, Int(right) + 20, Int(foot + 76))


def times(step: Step, path: String) raises:
    """Which nodes G5 has. Its 2445 edges are left out: they hide the pattern."""
    var top = 86.0
    var tall = 1100.0
    var column = 46.0
    var left = 90.0
    var right = left + column * 13 + 20
    var s = Scene()
    s.text(20, 26, "The 639 nodes of G5, at 65 times", 16, INK, "start", True)
    s.text(20, 48, "Columns are the 14 vertices of G4. Down is time, to scale. Edges left out.", 13, INK, "start")
    var marks: List[String] = ["t = 0", "1/4", "1/2", "3/4", "t = 1"]
    for i in range(len(marks)):
        var y = top + tall * Float64(i) / 4
        s.line(66, y, right, y, INK, 0.4, "1 5", 0.5)
        s.text(20, y + 4, marks[i], 12, INK, "start")
    for i in range(step.u.graph.size()):
        var x = left + column * Float64(step.u.vertex[i])
        var y = top + tall * step.time[i]
        s.circle(x, y, 2.4, INK, 1.0, "", not step.u.alive[i])
    save(s, path, Int(right) + 20, Int(top + tall + 30))


def reading_text(rule: Int, step: Step, i: Int) -> String:
    var t = step.u.clock[i].copy()
    if rule == FRACTION:
        return String(t.a) if t.b == 1 else String(t.a, "/", t.b)
    if rule == ENDS and t.a > step.u.longest:
        return "end"
    if rule == LEFT:
        return String(t.a, " left")
    if rule == BOTH:
        return "start" if t.a == 0 else String(t.a, " of ", t.b)
    return String(t.a)


def compare(path: String) raises:
    """G4 under six clocks, a row for each reading."""
    var rules: List[Int] = [STEPS, FRACTION, ENDS, LEFT, BOTH, CYCLE]
    var titles: List[String] = [
        "steps taken, i (U)", "fraction of the lasso, i/L", "i, but one reading at the end",
        "steps left, L − i", "i and L together", "i mod 2",
    ]
    var wide = 330.0
    var tall = 370.0
    var column = 50.0
    var row = 40.0
    var r = 5.0
    var s = Scene()
    s.text(20, 26, "G4 of the history 0^ω under six clocks", 16, INK, "start", True)
    for k in range(len(rules)):
        var steps = history(rules[k], 4)
        ref step = steps[2]
        var left = 20 + wide * Float64(k % 3)
        var top = 60 + tall * Float64(k // 3)
        var size = step.u.graph.size()
        s.text(left, top, titles[k], 13, INK, "start", True)
        s.text(left, top + 18, String(size, " nodes"), 12, INK, "start")
        var x = List[Float64]()
        var y = List[Float64]()
        var rank = -1
        for i in range(size):
            if i == 0 or step.time[i] != step.time[i - 1]:
                rank += 1
                s.text(left, top + 44 + row * Float64(rank), reading_text(rules[k], step, i), 11, INK, "start")
            x.append(left + 66 + column * Float64(step.u.vertex[i]))
            y.append(top + 40 + row * Float64(rank))
        for a in range(size):
            for b in step.u.graph.adj[a]:
                if b < a:
                    continue
                if passes_through(x, y, a, b, r):
                    var dx = x[b] - x[a]
                    var dy = y[b] - y[a]
                    var n = (dx * dx + dy * dy) ** 0.5
                    s.path(
                        String("M", x[a], " ", y[a], " Q", (x[a] + x[b]) / 2 - 24 * dy / n, " ",
                               (y[a] + y[b]) / 2 + 24 * dx / n, " ", x[b], " ", y[b]),
                        INK, 1.0,
                    )
                else:
                    s.edge(x[a], y[a], x[b], y[b], r, INK, 1.0, 0.0)
        for i in range(size):
            s.circle(x[i], y[i], r, INK, 3.0 if i == step.u.root else 1.2, "", not step.u.alive[i])
    var foot = 60 + 2 * tall
    s.text(20, foot, "A row is a reading of the clock, in order; rows are not to scale. A column is a vertex of that rule's G3.", 13, INK, "start")
    s.text(20, foot + 19, "The thick node is the next root. No arrowheads: the clocks order the nodes differently.", 13, INK, "start")
    s.dead_key(20, foot + 42)
    save(s, path, Int(20 + 3 * wide), Int(foot + 56))


def growth(path: String) raises:
    """log2 of the number of nodes, for every clock."""
    var names: List[String] = [
        "i and L", "steps left", "steps (U)", "fraction", "one end", "i mod 4", "i mod 3", "i mod 2", "i mod 1",
    ]
    var rules: List[Int] = [BOTH, LEFT, STEPS, FRACTION, ENDS, CYCLE, CYCLE, CYCLE, CYCLE]
    var periods: List[Int] = [2, 2, 2, 2, 2, 4, 3, 2, 1]
    # as far as listing every path stays quick
    var last: List[Int] = [7, 6, 6, 5, 5, 6, 5, 7, 7]
    var left = 70.0
    var across = 100.0
    var up = 34.0
    var bottom = 560.0
    var s = Scene()
    s.text(20, 26, "Nodes of G1, G2, ... along 0^ω", 16, INK, "start", True)
    for e in range(0, 15, 2):
        var y = bottom - up * Float64(e)
        s.line(left, y, left + 6 * across, y, INK, 0.4, "1 5", 0.4)
        s.text(left - 10, y + 4, String(1 << e), 11, INK, "end")
    for k in range(1, 8):
        s.text(left + across * Float64(k - 1), bottom + 22, String("G", k), 12)
    for j in range(len(rules)):
        var steps = history(rules[j], last[j], periods[j])
        var bounded = rules[j] == CYCLE
        var color = ORANGE if bounded else INK
        var x = left
        var y = bottom
        s.circle(x, y, 2.5, color, 1.2)
        var size = 1
        for k in range(len(steps)):
            size = steps[k].u.graph.size()
            var nx = left + across * Float64(k + 1)
            var ny = bottom - up * log2(Float64(size))
            s.line(x, y, nx, ny, color, 1.4, "5 3" if bounded else "")
            s.circle(nx, ny, 2.5, color, 1.2)
            x = nx
            y = ny
        var label = String(names[j], ": ", size)
        if rules[j] == ENDS:  # the other lines run to its right
            s.text(x - 9, y - 6, label, 12, color, "end")
        else:
            s.text(x + 8, y + 4, label, 12, color, "start")
    s.text(20, bottom + 52, "Height is log2 of the count. Dashed: clocks with a fixed number of readings.", 13, INK, "start")
    save(s, path, Int(left + 6 * across + 140), Int(bottom + 70))


def main() raises:
    var steps = history(FRACTION, 5)
    small(steps, "figures/clocks/fraction-g2-g4.svg")
    times(steps[3], "figures/clocks/fraction-g5.svg")
    compare("figures/clocks/g4.svg")
    growth("figures/clocks/growth.svg")
