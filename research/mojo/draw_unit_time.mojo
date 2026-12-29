"""The geometry and totality of unit time (docs/other-rules/clocks.md).

    mojo run -I mojo mojo/draw_unit_time.mojo
"""

from figures.scene import Scene, INK, ORANGE
from figures.render import save
from figures.bend import passes_through, curve
from unfolding.graph import Graph
from unfolding.timed import unfold_by, reading, STEPS, FRACTION, LEFT
from unfolding.timed_total import History, start, every_root, label_after, Union


def projections(path: String, longest: Int) raises:
    """The positions (i, L) of every lasso up to `longest`, and the ones each
    clock merges: those on one line."""
    var rules: List[Int] = [STEPS, FRACTION, LEFT]
    var titles: List[String] = ["steps: i", "unit time: i/L", "steps left: L − i"]
    var cell = 46.0
    var wide = cell * Float64(longest) + 90
    var top = 90.0
    var s = Scene()
    s.text(20, 26, "A clock merges the positions on one line", 16, INK, "start", True)
    for k in range(len(rules)):
        var left = 50 + wide * Float64(k)
        s.text(left, 56, titles[k], 13, INK, "start", True)
        var names = List[String]()
        var first = List[Int]()  # each line's ends, as i + (longest + 1) L
        var last = List[Int]()
        for length in range(1, longest + 1):
            for i in range(length + 1):
                var t = reading(rules[k], i, length)
                var name = label_after("", t)
                var here = i + (longest + 1) * length
                var at = -1
                for j in range(len(names)):
                    if names[j] == name:
                        at = j
                if at < 0:
                    names.append(name)
                    first.append(here)
                    last.append(here)
                else:
                    last[at] = here
        for j in range(len(names)):
            var i0 = first[j] % (longest + 1)
            var l0 = first[j] // (longest + 1)
            # A ray starts at the apex, before the first step.
            if rules[k] == FRACTION:
                i0 = 0
                l0 = 0
            var x = left + cell * Float64(last[j] % (longest + 1))
            var y = top + cell * Float64(last[j] // (longest + 1))
            s.line(left + cell * Float64(i0), top + cell * Float64(l0), x, y, ORANGE, 1.0)
            s.text(x, y + 20, names[j], 9)
        for length in range(longest + 1):
            for i in range(length + 1):
                s.circle(left + cell * Float64(i), top + cell * Float64(length), 3.0)
    for length in range(longest + 1):
        s.text(24, top + cell * Float64(length) + 4, String(length), 11)
    var foot = top + cell * Float64(longest) + 46
    s.text(20, foot, "A dot is the position after i steps (across) of a lasso of L steps (down). Under each line, its reading.", 13, INK, "start")
    save(s, path, Int(50 + wide * 3), Int(foot + 16))


def fan(path: String, edges: Int) raises:
    """Unit time on a path from its end: what every graph holds along its own
    longest path from the root."""
    var g = Graph(edges + 1)
    for v in range(edges):
        g.add_edge(v, v + 1)
    var u = unfold_by(FRACTION, g, 0)
    var left = 90.0
    var column = 130.0
    var top = 90.0
    var tall = 600.0
    var r = 4.0
    var s = Scene()
    s.text(20, 26, "Unit time on a path: a fan", 16, INK, "start", True)
    var x = List[Float64]()
    var y = List[Float64]()
    for i in range(u.graph.size()):
        var t = u.clock[i].copy()
        x.append(left + column * Float64(u.vertex[i]))
        y.append(top + tall * Float64(t.a) / Float64(t.b))
    for v in range(edges + 1):
        s.text(left + column * Float64(v), 58, String("p", v), 13)
    for a in range(u.graph.size()):
        if a == 0 or u.clock[a].a * u.clock[a - 1].b != u.clock[a - 1].a * u.clock[a].b:
            s.line(60, y[a], left + column * Float64(edges), y[a], INK, 0.4, "1 5", 0.3)
            s.text(20, y[a] + 4, label_after("", u.clock[a]), 12, INK, "start")
    for a in range(u.graph.size()):
        for b in u.graph.adj[a]:
            if b < a:
                continue
            # The rim joins the finished walks to the ends of the spokes.
            var rim = not u.alive[a] or not u.alive[b]
            var color = ORANGE if rim and a != 0 else INK
            if passes_through(x, y, a, b, r):
                curve(s, x[a], y[a], x[a] - 40, (y[a] + y[b]) / 2, x[b], y[b], r, color)
            else:
                s.edge(x[a], y[a], x[b], y[b], r, color, 1.2)
    for i in range(u.graph.size()):
        s.circle(x[i], y[i], r, INK, 3.0 if i == 0 else 1.2, "", not u.alive[i])
    var foot = top + tall + 34
    s.text(20, foot, "Grey: spokes, one lasso of each length, from the root (thick). Orange: the rim, through the finished walks.", 13, INK, "start")
    s.dead_key(20, foot + 22)
    s.text(20, foot + 44, "Down is time, to scale. Arrows point at birth.", 13, INK, "start")
    save(s, path, Int(max(left + column * Float64(edges) + 40, 800.0)), Int(foot + 60))


def born_before(a: String, b: String) raises -> Bool:
    """The first entry that differs is smaller in a."""
    var p = a.split(", ")
    var q = b.split(", ")
    for i in range(len(p)):
        if p[i] != q[i]:
            return value(String(p[i])) < value(String(q[i]))
    return False


def value(entry: String) raises -> Float64:
    var parts = entry.split("/")
    var x = Float64(atol(parts[0]))
    if len(parts) > 1:
        x /= Float64(atol(parts[1]))
    return x


def panel(
    mut s: Scene, merged: Union, columns: Dict[String, Int], left: Float64,
    column: Float64, top: Float64, tall: Float64,
) raises:
    var r = 4.0
    var x = List[Float64]()
    var y = List[Float64]()
    for i in range(merged.size()):
        var t = merged.readings[i].copy()
        x.append(left + column * Float64(columns[merged.prefixes[i]]))
        y.append(top + tall * Float64(t.a) / Float64(t.b))
    for e in range(len(merged.tail)):
        var a = merged.tail[e]
        var b = merged.head[e]
        if born_before(merged.labels[b], merged.labels[a]):
            a, b = b, a
        var mx = (x[a] + x[b]) / 2
        var my = (y[a] + y[b]) / 2
        if merged.prefixes[a] == merged.prefixes[b]:
            var bow = column * (0.1 + 0.3 * abs(y[b] - y[a]) / tall)
            curve(s, x[a], y[a], x[a] - bow, my, x[b], y[b], r, ORANGE)
        elif passes_through(x, y, a, b, r):
            curve(s, x[a], y[a], mx + 24, my - 24, x[b], y[b], r, INK)
        else:
            s.edge(x[a], y[a], x[b], y[b], r, INK, 0.8, 6.0, "", 0.7)
    for i in range(merged.size()):
        var t = merged.readings[i].copy()
        s.circle(x[i], y[i], r, INK, 1.2, "", t.a == t.b)


def totality(path: String) raises:
    """Every history's G3 and G4, merged by label."""
    var level: List[History] = [start()]
    var index = Dict[String, Int]()
    var unions = List[Union]()
    var columns = List[Dict[String, Int]]()
    var heads = List[List[String]]()
    for _ in range(3):
        level = every_root(FRACTION, level)
        var merged = Union(level, index)
        var column = Dict[String, Int]()
        var head = List[String]()
        # columns in the order the union one graph back numbered them
        var order = List[String](length=max(1, len(index)), fill="")
        for e in index.items():
            order[e.value] = e.key
        for name in order:
            column[name] = len(head)
            head.append(name)
        columns.append(column^)
        heads.append(head^)
        index = merged.index.copy()
        unions.append(merged^)

    var top = 100.0
    var tall = 640.0
    var column = 140.0
    var s = Scene()
    s.text(20, 26, "Every history at once, merged by label: unit time", 16, INK, "start", True)
    var lefts: List[Float64] = [110.0, 390.0]
    for k in range(2):
        var merged = k + 1
        var middle = lefts[k] + column * Float64(len(heads[merged]) - 1) / 2
        s.text(middle, 56, String("G", merged + 2, ": ", unions[merged].size(), " nodes"), 13)
        for c in range(len(heads[merged])):
            s.text(lefts[k] + column * Float64(c), 76, String("[", heads[merged][c], "]"), 12)
        panel(s, unions[merged], columns[merged], lefts[k], column, top, tall)
    var times: List[String] = ["0", "1/4", "1/3", "1/2", "2/3", "3/4", "1"]
    var right = lefts[1] + column * 5 + 30
    for name in times:
        var y = top + tall * value(name)
        s.line(56, y, right, y, INK, 0.4, "1 5", 0.3)
        s.text(20, y + 4, name, 12, INK, "start")
    var foot = top + tall + 36
    s.text(20, foot, "A column is a node of the union one graph back. Down is time. Orange: stays. Arrows point at birth.", 13, INK, "start")
    s.dead_key(20, foot + 22, "time 1: only lassos end there")
    save(s, path, Int(right + 30), Int(foot + 40))


def main() raises:
    projections("figures/clocks/projections.svg", 6)
    fan("figures/clocks/fan.svg", 4)
    totality("figures/clocks/totality.svg")
