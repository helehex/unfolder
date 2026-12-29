"""The figures of docs/rule/lattice.md, "Walks with no stopping rule": the two merge
count triangles of level 2, and where the walks of level 2 are.

Run from research/:

    mojo run -I mojo mojo/draw_counts.mojo
"""

from std.math import sqrt

from figures.scene import Scene, INK, BLUE, ORANGE, GREEN
from figures.render import save
from unfolding.counts import Region, CHAMBER, reset_count, clocked_counts

comptime R = 11.0
comptime DX = 40.0
comptime DY = 44.0


def node(mut s: Scene, x: Float64, y: Float64, count: Int, colour: String):
    s.circle(x, y, R, colour, 1.4)
    s.label(x, y, String(count), R, colour)


def triangles(path: String) raises:
    """M(v, d) and N(a, t): each number is the sum of those with an arrow into
    it, and of the jump's."""
    var last = 4
    var wide = 4
    var s = Scene()
    s.text(20, 24, "Walks into each node of level 2: two clocks", 14, INK, "start", True)
    var left = 70.0
    var right = left + DX * Float64(wide) + 120.0
    var top = 96.0

    def px(x0: Float64, v: Int) -> Float64:
        return x0 + DX * Float64(v)

    def py(d: Int) {imm top} -> Float64:
        return top + DY * Float64(d)

    s.text(left - 12, 50, "clock reset at the jump", 12, BLUE, "start", True)
    s.text(right - 12, 50, "no reset", 12, GREEN, "start", True)
    for side in range(2):
        var x0 = left if side == 0 else right
        for d in range(last):
            for v in range(wide + 1):
                for w in range(v - 1, v + 2):
                    if 0 <= w and w <= wide and (side == 0 or (v <= d and w <= d + 1)):
                        s.edge(px(x0, v), py(d), px(x0, w), py(d + 1), R, INK, 0.8, 5.0, "", 0.7)
        s.text(x0 + DX * Float64(wide) / 2, 66, "position", 11, INK)
    var two = clocked_counts(2, last + 1)
    for d in range(last + 1):
        s.text(22, py(d) + 4, String(d), 11, INK, "start")
        for v in range(wide + 1):
            node(s, px(left, v), py(d), reset_count([v, d]), BLUE)
            if v <= d:
                node(s, px(right, v), py(d), two[1][d][v], GREEN)
    # the jumps: into depth 0 when the clock resets, into position = time when not
    for v in range(wide + 1):
        s.edge(px(left, v), py(0) - 28, px(left, v), py(0), R, ORANGE, 1.6, 6.0)
        s.edge(px(right, v) + 24, py(v) - 24, px(right, v), py(v), R, ORANGE, 1.6, 6.0)
    var foot = py(last) + 34
    var notes: List[String] = [
        "Down the side: depth (reset) or time (no reset). Arrows are the way walks go.",
        "A number is the sum of those with an arrow into it; an orange jump brings 1.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 16 * Float64(i), notes[i], 11, INK, "start")
    save(s, path, Int(right + DX * Float64(wide) + 50), Int(foot + 28))


def cloud(path: String) raises:
    """Where the walks of n moves on the chamber of L_2 from the origin end."""
    var n = 24
    var step = 13.0
    var region = Region(2, n + 1, CHAMBER)
    var now = List[Float64](length=region.size(), fill=0.0)
    var next = now.copy()
    now[0] = 1.0
    for _ in range(n):
        region.spread(now, next)
        swap(now, next)
    var most = 0.0
    var total = 0.0
    var mean0 = 0.0
    var mean1 = 0.0
    for i in range(region.size()):
        most = max(most, now[i])
        total += now[i]
        mean0 += now[i] * Float64(region.points[i][0])
        mean1 += now[i] * Float64(region.points[i][1])
    mean0 /= total
    mean1 /= total

    var left = 40.0
    var top = 70.0

    def px(a: Float64) {imm left, imm step} -> Float64:
        return left + step * a

    var s = Scene()
    s.text(20, 24, "Where the walks of 24 moves on level 2 end", 14, INK, "start", True)
    var wide = 16
    var deep = 18
    s.line(px(0), top, px(0), top + step * Float64(deep), ORANGE, 1.4)
    s.line(px(0), top, px(Float64(wide)), top + step * Float64(wide), ORANGE, 1.4)
    s.text(px(Float64(wide)) + 6, top + step * Float64(wide), "x1 = x2", 11, ORANGE, "start")
    s.text(px(0) - 4, top + step * Float64(deep) + 14, "x1 = 0", 11, ORANGE, "start")
    s.text(px(Float64(wide) / 2), 48, "x1 across, x2 down", 11, INK)
    for i in range(region.size()):
        var a = region.points[i][0]
        var b = region.points[i][1]
        if a <= wide and b <= deep and now[i] / most > 0.004:
            s.circle(px(Float64(a)), top + step * Float64(b), 6.0 * sqrt(now[i] / most), BLUE, 1.2)
    s.circle(px(mean0), top + step * mean1, 3.0, GREEN, 2.4)
    var foot = top + step * Float64(deep) + 36
    var notes: List[String] = [
        "Area: the share of walks ending there. Green: the mean.",
        "Orange: the walls of the chamber.",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 16 * Float64(i), notes[i], 11, INK, "start")
    save(s, path, Int(px(Float64(wide)) + 80), Int(foot + 28))


def main() raises:
    triangles("figures/lattice/counts.svg")
    cloud("figures/lattice/cloud.svg")
