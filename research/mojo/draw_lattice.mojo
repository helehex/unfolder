"""The figures of docs/rule/lattice.md: what each rule keeps of the lattice, where each
clock puts its merge, and the lattice over a seed graph.

Run from research/:

    mojo run -I mojo mojo/draw_lattice.mojo
"""

from figures.scene import Scene, INK, BLUE, ORANGE, GREEN
from figures.render import save
from unfolding.total import Level, total_under
from unfolding.repeats import Adj, Rule, Runs, Trail, EdgeBirth, advance


struct Cut(Copyable, Movable):
    """G3 of the always-origin history under one rule, as lattice points."""

    var points: List[Tuple[Int, Int]]
    var edges: List[Tuple[Int, Int]]

    def __init__(out self, var points: List[Tuple[Int, Int]], var edges: List[Tuple[Int, Int]]):
        self.points = points^
        self.edges = edges^


def cut[R: Rule](var rule: R) raises -> Cut:
    var g: Adj = [List[Int]()]
    var two = advance(g, rule, 0)
    var three = advance(g, rule, 0)
    var points = List[Tuple[Int, Int]]()
    for i in range(len(three.vertex)):
        points.append((two.depth[three.vertex[i]], three.depth[i]))
    var edges = List[Tuple[Int, Int]]()
    for a in range(len(g)):
        for b in g[a]:
            if a < b:
                edges.append((a, b))
    return Cut(points^, edges^)


def figure(path: String) raises:
    var cuts = List[Cut]()
    cuts.append(cut(Runs(1)))
    cuts.append(cut(EdgeBirth()))
    cuts.append(cut(Trail()))
    var titles: List[String] = ["ends on a repeated node", "repeated birth node among its edges", "ends on a repeated edge"]
    var colours: List[String] = [BLUE, ORANGE, GREEN]
    var wide = 0
    var deep = 0
    for c in cuts:
        for p in c.points:
            wide = max(wide, p[0])
            deep = max(deep, p[1])

    var dx = 34.0
    var dy = 34.0
    var each = dx * Float64(wide) + 140.0
    var s = Scene()
    s.text(20, 26, "One lattice, a different cut for each rule: G3", 16, INK, "start", True)
    for i in range(len(cuts)):
        var x0 = 60.0 + each * Float64(i)

        def px(a: Int) {imm x0, imm dx} -> Float64:
            return x0 + dx * Float64(a)

        def py(d: Int) {imm dy} -> Float64:
            return 90.0 + dy * Float64(d)

        s.text(x0 - 6, 54, titles[i], 13, colours[i], "start", True)
        s.text(x0 - 6, 70, String(len(cuts[i].points), " nodes"), 11, INK, "start")
        # the lattice: points x <= d, steps of 1 in d alone or in both
        for a in range(wide + 1):
            for d in range(a, deep + 1):
                if d < deep:
                    for b in range(a - 1, a + 2):
                        if 0 <= b and b <= wide and b <= d + 1:
                            s.line(px(a), py(d), px(b), py(d + 1), INK, 0.5, "2 3", 0.45)
                s.circle(px(a), py(d), 1.6, INK, 0.8)
        ref c = cuts[i]
        for e in c.edges:
            var a = c.points[e[0]]
            var b = c.points[e[1]]
            # arrows point at birth: the first coordinate that differs increases
            if a > b:
                a, b = b, a
            s.edge(px(a[0]), py(a[1]), px(b[0]), py(b[1]), 4, colours[i], 1.8, 5.0)
        for p in c.points:
            s.circle(px(p[0]), py(p[1]), 4, colours[i], 1.6)
    for d in range(deep + 1):
        s.text(20, 94.0 + dy * Float64(d), String(d), 11, INK, "start")
    var foot = 90.0 + dy * Float64(deep) + 30
    var notes: List[String] = [
        "A node is its two depths: across the first, down the second. Dotted: the whole lattice.",
        "Each rule keeps some of its edges. None adds one.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 18 * Float64(i), notes[i], 12, INK, "start")
    save(s, path, Int(max(60.0 + each * Float64(len(cuts)), 560.0)), Int(foot + 36))


def placements(path: String) raises:
    """Three clocks' merges of the walks on the graphs jumped to from G2, all in
    the lattice L_2: a label's two entries are across and down."""
    var titles: List[String] = ["reset at each jump", "jumps cost 0", "jumps cost 1"]
    var colours: List[String] = [BLUE, ORANGE, GREEN]
    var levels = List[List[Level]]()
    levels.append(total_under(3, Runs(1), False))
    levels.append(total_under(3, Runs(1), True))
    levels.append(total_under(3, Runs(1), True))

    var wide = 3
    var deep = 6
    var dx = 34.0
    var dy = 34.0
    var each = dx * Float64(wide) + 100.0
    var s = Scene()
    s.text(20, 26, "Every clock in one lattice: the walks on the G2s", 16, INK, "start", True)
    for i in range(3):
        var x0 = 60.0 + each * Float64(i)

        def px(a: Int) {imm x0, imm dx} -> Float64:
            return x0 + dx * Float64(a)

        def py(d: Int) {imm dy} -> Float64:
            return 80.0 + dy * Float64(d)

        s.text(x0 - 6, 54, titles[i], 13, colours[i], "start", True)
        for a in range(wide + 1):
            for d in range(deep + 1):
                if d < deep:
                    for b in range(a - 1, a + 2):
                        if 0 <= b and b <= wide:
                            s.line(px(a), py(d), px(b), py(d + 1), INK, 0.5, "2 3", 0.35)
                s.circle(px(a), py(d), 1.6, INK, 0.8)
        ref level = levels[i][2]

        def point(n: Int) {imm level, imm i} -> Tuple[Int, Int]:
            var first = level.words[n][0]
            var second = level.words[n][1]
            # entry j of a standard label counts j + 1 jumps
            if i == 1:
                return (first - 1, second - 2)
            return (first, second)

        for e in range(len(level.tail)):
            var a = point(level.tail[e])
            var b = point(level.head[e])
            if a > b:
                a, b = b, a
            s.edge(px(a[0]), py(a[1]), px(b[0]), py(b[1]), 4, colours[i], 1.8, 5.0)
        for n in range(level.size()):
            var p = point(n)
            s.circle(px(p[0]), py(p[1]), 4, colours[i], 1.6)
    for d in range(deep + 1):
        s.text(20, 84.0 + dy * Float64(d), String(d), 11, INK, "start")
    var foot = 80.0 + dy * Float64(deep) + 30
    var notes: List[String] = [
        "A node is its label: across the first entry, down the second. The same steps serve all three.",
        "Free jumps and standard clock differ by a shift of (1, 2). Reset is not a shift: it lays every graph at the top.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 18 * Float64(i), notes[i], 12, INK, "start")
    save(s, path, Int(max(60.0 + each * 3.0, 640.0)), Int(foot + 36))


def seeds(path: String) raises:
    """One step from three seeds: a column for each seed vertex, a row for each
    depth, so the lattice is the seed, with a loop at each vertex, times a line."""
    var names: List[String] = ["one vertex", "an edge", "a triangle"]
    var colours: List[String] = [BLUE, ORANGE, GREEN]
    var graphs: List[Adj] = [[List[Int]()], [[1], [0]], [[1, 2], [0, 2], [0, 1]]]
    var letters: List[String] = ["a", "b", "c"]
    var dx = 56.0
    var dy = 56.0
    var deep = 3
    var s = Scene()
    s.text(20, 26, "One step from a seed, walking from a", 16, INK, "start", True)
    var x0 = 60.0
    for i in range(len(graphs)):
        ref seed = graphs[i]
        var n = len(seed)

        def px(v: Int) {imm x0, imm dx} -> Float64:
            return x0 + dx * Float64(v)

        def py(d: Int) {imm dy} -> Float64:
            return 100.0 + dy * Float64(d)

        s.text(x0 - 6, 54, names[i], 13, colours[i], "start", True)
        for v in range(n):
            s.text(px(v), 78, letters[v], 11, INK, "middle")
            for d in range(deep + 1):
                if d < deep:
                    for w in range(n):
                        if w == v or w in seed[v]:
                            s.line(px(v), py(d), px(w), py(d + 1), INK, 0.5, "2 3", 0.4)
                s.circle(px(v), py(d), 1.6, INK, 0.8)
        var rule = Runs(1)
        var g = seed.copy()
        var step = advance(g, rule, 0)
        for a in range(len(g)):
            for b in g[a]:
                # arrows point at birth: to the greater depth
                if step.depth[a] < step.depth[b]:
                    s.edge(
                        px(step.vertex[a]), py(step.depth[a]),
                        px(step.vertex[b]), py(step.depth[b]),
                        4, colours[i], 1.8, 5.0,
                    )
        for a in range(len(g)):
            s.circle(px(step.vertex[a]), py(step.depth[a]), 4, colours[i], 1.6)
        x0 += dx * Float64(n - 1) + 130.0
    for d in range(deep + 1):
        s.text(20, 104.0 + dy * Float64(d), String(d), 11, INK, "start")
    var foot = 100.0 + dy * Float64(deep) + 34
    var notes: List[String] = [
        "Across: the seed vertex. Down: the depth. Dotted: the lattice over the seed.",
        "Coloured: G2, the steps the walks on the seed allow.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 18 * Float64(i), notes[i], 12, INK, "start")
    save(s, path, Int(max(x0, 480.0)), Int(foot + 36))


def main() raises:
    seeds("figures/lattice/seeds.svg")
    figure("figures/lattice/cuts.svg")
    placements("figures/lattice/clocks.svg")
