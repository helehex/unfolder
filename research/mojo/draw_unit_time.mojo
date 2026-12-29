"""The history 0^w unfolded in unit time (docs/unit-time.md).

    mojo run -I mojo mojo/draw_unit_time.mojo

Down is the time within one unfolding, 0 to 1, to scale. Columns are the
vertices of the previous graph. A stay is bowed so that it misses the nodes of
its column. An arrow points the way it was born.
"""

from figures.scene import Scene, INK, ORANGE
from figures.render import save
from unfolding.graph import Graph
from unfolding.unit_time import UnitUnfolding, unfold_unit


struct Step(Movable):
    """One graph of the history, with what drawing it needs."""

    var u: UnitUnfolding
    var names: List[String]
    """Each node's times, one per unfolding: [0, 1/2]."""
    var born: List[List[Float64]]
    """The same as numbers, to tell which end of an edge was born first."""

    def __init__(out self, var u: UnitUnfolding, names: List[String], born: List[List[Float64]]):
        var mine = List[String]()
        var times = List[List[Float64]]()
        for i in range(u.graph.size()):
            var v = u.vertex[i]
            mine.append(u.time(i) if names[v] == "" else names[v] + ", " + u.time(i))
            var word = born[v].copy()
            word.append(Float64(u.num[i]) / Float64(u.den[i]))
            times.append(word^)
        self.u = u^
        self.names = mine^
        self.born = times^


def before(a: List[Float64], b: List[Float64]) -> Bool:
    """The first entry that differs is smaller in a."""
    for i in range(len(a)):
        if a[i] != b[i]:
            return a[i] < b[i]
    return False


def history(graphs: Int) raises -> List[Step]:
    """G2 .. G(graphs) of 0^w: node 0 is always the root."""
    var out = List[Step]()
    var g = Graph(1)
    var names: List[String] = [""]
    var born: List[List[Float64]] = [List[Float64]()]
    for _ in range(graphs - 1):
        var step = Step(unfold_unit(g, 0), names, born)
        g = step.u.graph.copy()
        names = step.names.copy()
        born = step.born.copy()
        out.append(step^)
    return out^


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
        y.append(top + tall * step.born[i][len(step.born[i]) - 1])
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
        s.circle(x[i], y[i], r, INK, 1.2, "", step.u.num[i] == step.u.den[i])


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
        var y = top + tall * step.born[i][len(step.born[i]) - 1]
        s.circle(x, y, 2.4, INK, 1.0, "", step.u.num[i] == step.u.den[i])
    save(s, path, Int(right) + 20, Int(top + tall + 30))


def main() raises:
    var steps = history(5)
    var sizes: List[Int] = [2, 4, 14, 639]
    for k in range(4):
        if steps[k].u.graph.size() != sizes[k]:
            raise Error("sizes changed")
    small(steps, "figures/unit-time/g2-g4.svg")
    times(steps[3], "figures/unit-time/g5.svg")
