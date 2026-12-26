"""Figures and checks for docs/ingredients.md.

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


def memory_figure() raises:
    """G3 as pairs (vertex of G2, depth), under three memories."""
    var s = Scene()
    s.text(
        20, 26, "A memory only decides how far the lattice is cut", 16, INK,
        "start", True,
    )
    var titles: List[String] = [
        "stop at the first repeat",
        "one more visit",
        "never stop",
    ]
    var notes: List[String] = ["G3: 5 nodes", "G3: 9 nodes", "G3: infinite"]
    var colors: List[String] = [ORANGE, BLUE, PURPLE]
    var columns: List[Int] = [2, 2, 5]
    var depths: List[Int] = [2, 4, 4]
    var left: List[Float64] = [70.0, 250.0, 430.0]
    for p in range(3):
        var x0 = left[p]
        var mid = x0 + 20.0 * f(columns[p] - 1)
        s.text(mid, 58, titles[p], 13, colors[p], "middle", True)
        s.text(mid, 76, notes[p], 12)
        for a in range(columns[p]):
            s.text(x0 + 40.0 * f(a), 104, String(a), 12)
            for d in range(a, depths[p] + 1):
                if d < depths[p]:
                    for b in range(a - 1, a + 2):
                        if 0 <= b < columns[p] and b <= d + 1:
                            var upper = (x0 + 40.0 * f(a), 124.0 + 52.0 * f(d))
                            var lower = (
                                x0 + 40.0 * f(b), 124.0 + 52.0 * f(d + 1),
                            )
                            # birth arrow: the first coordinate that changes grows
                            var up = b < a
                            var tail = lower if up else upper
                            var head = upper if up else lower
                            s.edge(
                                tail[0], tail[1], head[0], head[1], 6.0, INK,
                                1.1, 6.0,
                            )
                # From vertex 0 of G2, the edge 0-1: the walks still going
                # visit 0 at even lengths, up to the number of visits allowed.
                var alive = p == 2 or (d % 2 == a and d < 2 * (p + 1))
                s.circle(
                    x0 + 40.0 * f(a), 124.0 + 52.0 * f(d), 6.0, colors[p],
                    2.8 if d == 0 else 1.8, "", not alive,
                )
    # the last panel goes on
    for a in range(5):
        s.line(
            430.0 + 40.0 * f(a), 342, 430.0 + 40.0 * f(a), 362, PURPLE, 1.4,
            "2 4",
        )
    s.line(602, 332, 628, 332, PURPLE, 1.4, "2 4")
    for d in range(5):
        s.text(34, 128.0 + 52.0 * f(d), String(d), 12)
    s.text(20, 388, "Columns are vertices of G2, depth runs down, arrows are birth arrows. A stay only ends a walk.", 12, INK, "start")
    s.dead_key(20, 412, "dashed: dead, no walk that could still go on ends there", 12)
    save(s, "figures/ingredients/memory.svg", 660, 426)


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


def main() raises:
    var ball = wedge_ball(5)
    print("ball of radius 5 in U(G3, r):", ball, "against (R+1)^3 =", 6**3)
    if ball != 256:
        raise Error("unexpected ball")
    memory_figure()
    schedule_figure()
