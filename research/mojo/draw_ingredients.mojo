"""Figures and checks for docs/growth/ingredients.md.

Run from research/:

    mojo run -I mojo -I experiments mojo/draw_ingredients.mojo
"""

from std.math import log2

from figures.scene import Scene, INK, ORANGE, BLUE, PURPLE
from figures.render import save
from variants import Rule, unfold


def f(x: Int) -> Float64:
    return Float64(x)


# ---------------------------------------------------------------- the ball bound


def wedge_ball(radius: Int) -> Int:
    """Nodes within `radius` of the origin of U(G3, r), walks never stopping.

    G3 is the wedge of pairs a <= b, with (a, b) joined to (a', b + 1) when a' is
    a - 1, a or a + 1. The root r = (10, 20) is far from its sides. In U(G3, r)
    the pair (v, d) is a node when d >= dist(r, v), and that is its distance.
    """
    var side = 40
    var dist = List[Int](length=side * side, fill=-1)
    dist[10 * side + 20] = 0
    var queue: List[Int] = [10 * side + 20]
    var head = 0
    var total = 0
    while head < len(queue):
        var v = queue[head]
        head += 1
        if dist[v] > radius:
            continue
        total += radius - dist[v] + 1
        var a = v // side
        var b = v % side
        # stay, down and up
        var near = List[Int]()
        for c in range(a - 1, a + 2):
            if 0 <= c <= b + 1 and b + 1 < side:
                near.append(c * side + b + 1)
            if 0 <= c <= b - 1:
                near.append(c * side + b - 1)
        for w in near:
            if dist[w] < 0:
                dist[w] = dist[v] + 1
                queue.append(w)
    return total


# ---------------------------------------------------------------- memory


def graph3(visits: Int) -> Tuple[Int, Int]:
    """Nodes and edges of G3 when a vertex may be visited `visits` times."""
    var rule = Rule("", False, False, True, visits, False)
    var g: List[List[Int]] = [List[Int]()]
    for _ in range(2):
        g = unfold(g, rule)
    var pairs = List[Int]()
    for a in range(len(g)):
        for b in g[a]:
            var key = min(a, b) * len(g) + max(a, b)
            if key not in pairs:
                pairs.append(key)
    return (len(g), len(pairs))


def memory_figure() raises:
    """G3 inside the full lattice of pairs (vertex of G2, depth)."""
    var s = Scene()
    s.text(
        20, 26, "A memory only decides how much of the lattice is cut", 16,
        INK, "start", True,
    )
    var titles: List[String] = [
        "stop at the first repeat",
        "one more visit",
        "never stop",
    ]
    var notes: List[String] = [
        "G3: 5 nodes, 4 edges",
        "G3: 9 nodes, 8 edges",
        "G3: infinite",
    ]
    var left: List[Float64] = [64.0, 320.0, 576.0]
    var last = 4  # the last column and depth drawn
    var r = 4.0

    def px(p: Int, a: Int) {imm left} -> Float64:
        return left[p] + 44.0 * f(a)

    def py(d: Int) -> Float64:
        return 128.0 + 60.0 * f(d)

    for p in range(3):
        var mid = px(p, 2)
        s.text(mid, 58, titles[p], 13, INK, "middle", True)
        s.text(mid, 76, notes[p], 12)

        # A node is in the graph if a <= d, a is a vertex of G2 and d is in
        # reach. It is alive if a walk that could still go on ends there: under
        # `v` visits, from vertex 0 of the edge 0-1 of G2, when d = a (mod 2)
        # and d < 2v.
        var width = 5 if p == 2 else 2
        var deepest = 2 if p == 0 else last

        def present(a: Int, d: Int) {imm width, imm deepest} -> Bool:
            return a < width and a <= d and d <= deepest

        def alive(a: Int, d: Int) {imm p} -> Bool:
            return p == 2 or (d % 2 == a and d < 2 * (p + 1))

        var nodes = 0
        var edges = 0
        for a in range(last + 1):
            s.text(px(p, a), 104, String(a), 12)
            for d in range(a, last + 1):
                if present(a, d):
                    nodes += 1
                    s.circle(
                        px(p, a), py(d), r, INK, 2.8 if d == 0 else 1.4, "",
                        not alive(a, d),
                    )
                else:
                    s.circle(px(p, a), py(d), 1.5, ORANGE, 1.2)
                if d == last:
                    continue
                for b in range(max(0, a - 1), min(last, a + 1) + 1):
                    if b > d + 1:
                        continue
                    # U joins (a, d) to (b, d + 1) when a walk goes on at (a, d)
                    if present(a, d) and alive(a, d) and present(b, d + 1):
                        edges += 1
                        # birth arrow: the first coordinate that changes grows
                        var up = b < a
                        s.edge(
                            px(p, b if up else a), py(d + 1 if up else d),
                            px(p, a if up else b), py(d if up else d + 1),
                            r, INK, 1.2, 6.0,
                        )
                    else:
                        s.edge(
                            px(p, a), py(d), px(p, b), py(d + 1), r, ORANGE,
                            1.0, 0.0, "3 3", 0.7,
                        )
        if p < 2:
            var want = graph3(p + 1)
            if nodes != want[0] or edges != want[1]:
                raise Error("the drawing of G3 does not match the rule")

    # the full lattice goes on
    for p in range(3):
        for a in range(last + 1):
            var color = INK if p == 2 else ORANGE
            s.line(px(p, a), py(last) + 9, px(p, a), py(last) + 28, color, 1.2, "2 4")
    for d in range(last + 1):
        s.text(30, py(d) + 4, String(d), 12)
    s.text(20, 416, "Columns are vertices of G2, rows are depths, arrows are birth arrows. A stay only ends a walk.", 12, INK, "start")
    s.line(20, 434, 52, 434, ORANGE, 1.0, "3 3")
    s.text(60, 438, "cut: in the full lattice, not in this graph", 12, INK, "start")
    s.dead_key(346, 438, "dead: no walk that could go on ends there", 12)
    save(s, "figures/ingredients/memory.svg", 780, 452)


# ---------------------------------------------------------------- schedules


def symmetric(g: List[List[Int]]) -> List[List[Int]]:
    var out = List[List[Int]]()
    for _ in range(len(g)):
        out.append(List[Int]())
    for a in range(len(g)):
        for b in g[a]:
            if b not in out[a]:
                out[a].append(b)
            if a not in out[b]:
                out[b].append(a)
    return out^


def schedule_sizes(every: Int, steps: Int) -> List[Int]:
    """Sizes when the arrows are forgotten on steps 0, every, 2 every, ...

    `every` = 0 never forgets. The root is always the origin. Stops after the
    first graph that is too large to unfold again.
    """
    var g: List[List[Int]] = [List[Int]()]
    var out: List[Int] = [1]
    for k in range(steps):
        if len(g) > 90:
            break
        if every > 0 and k % every == 0:
            g = symmetric(g)
        g = unfold(g, Rule("", True, False, True, 1, False))
        out.append(len(g))
    return out^


def schedule_figure() raises:
    var s = Scene()
    s.text(
        20, 26, "Every forgetting step counts, however rarely it comes", 16, INK,
        "start", True,
    )
    var names: List[String] = [
        "every step", "every 2nd step", "every 3rd step", "never",
    ]
    var colors: List[String] = [ORANGE, BLUE, PURPLE, INK]
    var every: List[Int] = [1, 2, 3, 0]

    def px(k: Int) -> Float64:
        return 70.0 + 62.0 * f(k - 1)

    def py(v: Float64) -> Float64:
        return 330.0 - 26.0 * v

    for v in range(0, 11, 2):
        s.line(70, py(f(v)), 566, py(f(v)), INK, 0.8, "", 0.35)
        s.text(58, py(f(v)) + 4, String(v), 12, INK, "end")
    for k in range(1, 10):
        s.text(px(k), 350, String(k), 12)
    s.text(318, 370, "k", 13)
    s.text(70, 52, "log2 of the number of nodes of G_k", 12, INK, "start")

    for p in range(4):
        var sizes = schedule_sizes(every[p], 8)
        print(names[p], end=":")
        for v in sizes:
            print("", v, end="")
        print()
        for i in range(len(sizes)):
            var y = py(log2(f(sizes[i])))
            if i > 0:
                s.line(px(i), py(log2(f(sizes[i - 1]))), px(i + 1), y, colors[p], 1.8)
            s.circle(px(i + 1), y, 3.5, colors[p], 2.0)
        s.line(590, 90.0 + 24.0 * f(p), 616, 90.0 + 24.0 * f(p), colors[p], 2.2)
        s.text(624, 94.0 + 24.0 * f(p), names[p], 12, INK, "start")
    s.text(590, 66, "arrows forgotten", 12, INK, "start")
    s.text(20, 394, "Root at the origin. A line stops where the next graph was not computed.", 12, INK, "start")
    save(s, "figures/ingredients/schedules.svg", 730, 408)


# ---------------------------------------------------------------- cut walks


def gadget_figure() raises:
    """The walk of the cut lemma: meander, step off, then a shortest way."""
    var s = Scene()
    s.text(20, 26, "A short walk still reaches most of the box with many lengths", 16, INK, "start", True)
    var r = 4.0
    var unit = 26.0

    def grid(mut s: Scene, x0: Float64, cols: Int) {imm unit}:
        for i in range(cols + 1):
            for y in range(5):
                if (i + y) % 2 == 0:
                    s.circle(x0 + unit * f(i), 110.0 + unit * f(y), 1.5, INK, 1.0)

    # the meander: two teeth, of depth 3 and 1
    var path: List[Tuple[Int, Int]] = [
        (0, 0), (1, 1), (0, 2), (1, 3), (2, 4), (3, 3), (2, 2), (3, 1), (4, 0),
        (5, 1), (6, 2), (7, 1), (8, 0),
    ]
    var x0 = 48.0
    var x1 = 384.0
    grid(s, x0, 8)
    grid(s, x1, 8)
    s.text(x0 + 104, 60, "1. spend any even length", 13, INK, "middle", True)
    s.text(x0 + 104, 78, "a meander in one plane of the box", 12)
    s.text(x1 + 104, 60, "2. step off, 3. walk anywhere", 13, INK, "middle", True)
    s.text(x1 + 104, 78, "a slab the meander never touches", 12)

    def step(mut s: Scene, ax: Float64, ay: Float64, bx: Float64, by: Float64, color: String, dash: String = "") {imm r}:
        s.edge(ax, ay, bx, by, r, color, 1.6, 7.0, dash)

    for t in range(len(path)):
        var x = x0 + unit * f(path[t][0])
        var y = 110.0 + unit * f(path[t][1])
        s.circle(x, y, r, ORANGE, 2.8 if t == 0 else 1.4)
        if t > 0:
            step(s, x0 + unit * f(path[t - 1][0]), 110.0 + unit * f(path[t - 1][1]), x, y, ORANGE)
    s.text(x0 - 4, 100, "z", 12)

    var walk: List[Tuple[Int, Int]] = [(1, 1), (2, 2), (3, 3), (4, 2), (5, 3), (6, 2)]
    var sx = x0 + unit * 8.0
    var sy = 110.0
    step(s, sx, sy, x1 + unit, 110.0 + unit, BLUE, "4 3")
    for t in range(len(walk)):
        var x = x1 + unit * f(walk[t][0])
        var y = 110.0 + unit * f(walk[t][1])
        s.circle(x, y, r, BLUE, 1.4)
        if t > 0:
            step(s, x1 + unit * f(walk[t - 1][0]), 110.0 + unit * f(walk[t - 1][1]), x, y, BLUE)
    s.circle(x1 + unit * 6.0, 110.0 + unit * 2.0, 8.0, BLUE, 1.4)
    s.text(x1 + unit * 6.0, 110.0 + unit * 5.0 - 2.0, "any target", 12, BLUE)

    s.text(20, 248, "Two directions of the box are drawn flat, twice: the right copy is further along a third direction.", 12, INK, "start")
    s.text(20, 266, "Arrows show the order of travel here, not birth. z is where the shortest way from the origin enters.", 12, INK, "start")
    save(s, "figures/ingredients/cut.svg", 660, 280)


def rate_figure() raises:
    """The limit of log2 log2 |G_k| / k against the exponent of the cut."""
    var s = Scene()
    s.text(20, 26, "Walks cut at C |G|^b steps grow at rate log2(1 + b)", 14, INK, "start", True)

    def px(b: Float64) -> Float64:
        return 70.0 + 440.0 * b

    def py(v: Float64) -> Float64:
        return 290.0 - 220.0 * v

    for i in range(5):
        var v = 0.25 * f(i)
        s.line(70, py(v), 510, py(v), INK, 0.8, "", 0.35)
        s.text(60, py(v) + 4, String(v), 12, INK, "end")
    for i in range(6):
        var b = 0.2 * f(i)
        s.text(px(b), 310, String(i * 2 // 10) + "." + String(i * 2 % 10), 12)
    s.text(290, 330, "b, the exponent of the cut", 12)
    s.text(70, 52, "rate: log2 log2 |G_k| / k", 12, INK, "start")
    for i in range(100):
        var a = 0.01 * f(i)
        var b = 0.01 * f(i + 1)
        s.line(px(a), py(log2(1 + a)), px(b), py(log2(1 + b)), ORANGE, 2.2)
    # What a meander through m directions reaches: the m-step Fibonacci ratio.
    var ratio: List[Float64] = [1.6180, 1.8393, 1.9276]
    for i in range(3):
        var r = ratio[i]
        s.line(px(r - 1.0), py(log2(r)), px(1.0), py(log2(r)), INK, 1.2, "4 3")
        s.circle(px(r - 1.0), py(log2(r)), 3.0, ORANGE, 1.6)
        var nudge: List[Float64] = [4.0, 6.0, 3.0]
        s.text(px(1.0) + 8, py(log2(r)) + nudge[i], "m = " + String(i + 2), 11, INK, "start")
    s.circle(px(1.0), py(1.0), 4.0, ORANGE, 2.0)
    s.text(px(1.0) + 8, py(1.0) - 2, "no cut", 12, ORANGE, "start")
    s.text(px(0.30), py(0.55), "log2(1 + b), by hand", 12, ORANGE, "end")
    s.text(px(0.72), py(0.40), "dashed: how far this proof", 12)
    s.text(px(0.72), py(0.33), "gets with m directions", 12)
    save(s, "figures/ingredients/rate.svg", 600, 342)


def fold_figure() raises:
    """A long path in three directions: a meander over a meander."""
    var s = Scene()
    s.text(20, 26, "A long path through m directions: meander along the previous path", 16, INK, "start", True)
    var r = 3.5
    var unit = 24.0

    def teeth(n: Int) -> List[Tuple[Int, Int]]:
        var path: List[Tuple[Int, Int]] = [(0, 0)]
        for j in range(n):
            var c = 4 * j
            for y in range(1, 4):
                path.append((c + y % 2, y))
            path.append((c + 2, 4))
            for y in range(3, 0, -1):
                path.append((c + 2 + y % 2, y))
            path.append((c + 4, 0))
        return path^

    def draw(mut s: Scene, x0: Float64, y0: Float64, cols: Int, n: Int) {imm r, imm unit}:
        for i in range(cols + 1):
            for y in range(5):
                if (i + y) % 2 == 0:
                    s.circle(x0 + unit * f(i), y0 + unit * f(y), 1.5, INK, 1.0)
        var path = teeth(n)
        for t in range(len(path)):
            var x = x0 + unit * f(path[t][0])
            var y = y0 + unit * f(path[t][1])
            s.circle(x, y, r, ORANGE, 2.6 if t == 0 else 1.3)
            if t > 0:
                s.edge(x0 + unit * f(path[t - 1][0]), y0 + unit * f(path[t - 1][1]), x, y, r, ORANGE, 1.5, 6.0, "")

    var x0 = 92.0
    s.text(20, 62, "Directions 1 and 2: 9 columns give a path q of 16 steps.", 13, INK, "start", True)
    draw(s, x0, 80.0, 9, 2)
    s.text(x0 - 14, 84, "0", 11, INK, "end")
    s.text(x0 - 14, 132, "direction 2", 11, INK, "end")
    s.text(x0 + unit * 4.5, 200, "direction 1", 11)

    s.text(20, 238, "Directions q and 3: the same move along q gives a path of 24 steps.", 13, INK, "start", True)
    draw(s, x0, 256.0, 16, 3)
    s.text(x0 - 14, 308, "direction 3", 11, INK, "end")
    for i in range(0, 17, 4):
        s.text(x0 + unit * f(i), 370, "q(" + String(i) + ")", 11)

    s.text(20, 398, "Column i of the lower picture is the point q(i) of the upper one, so one step still changes every", 12, INK, "start")
    s.text(20, 415, "direction by one. Each new direction multiplies the length by about half its side.", 12, INK, "start")
    s.text(20, 432, "Arrows show the order of travel here, not birth.", 12, INK, "start")
    save(s, "figures/ingredients/fold.svg", 660, 444)


def main() raises:
    var ball = wedge_ball(5)
    print("ball of radius 5 in U(G3, r):", ball, "against (R+1)^3 =", 6**3)
    if ball != 256:
        raise Error("unexpected ball")
    memory_figure()
    schedule_figure()
    gadget_figure()
    rate_figure()
    fold_figure()
