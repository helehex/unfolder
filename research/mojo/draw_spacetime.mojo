"""A spacetime diagram of the total unfolding (docs/total-unfolding.md).

    mojo run -I mojo mojo/draw_spacetime.mojo       # 16 moves, about 90 s
    mojo run -I mojo mojo/draw_spacetime.mojo 14    # a few seconds

Time t is the number of moves. The walk at rest is the one that only jumps,
through [1], [1, 2], [1, 2, 3], ... Across is the number of steps x = t - jumps,
and twice x is the distance from the walk at rest (fewest edges in the merge).
At least 2x, by hand: from the walk at rest, x must go up by one on x of the
edges, each a step one row down, and as many more edges are needed to climb back
to the same time. That it is never more is checked here, node by node. A move
changes x by 0 or 1: a light cone. Written to build/figures/spacetime.svg.
"""

from std.bit import pop_count
from std.math import log
from std.sys import argv

from figures.scene import Scene, INK, BLUE, ORANGE
from figures.render import save
from unfolding.merged import Merged, merged_to


def distances(g: Merged, a: Int) -> List[Int]:
    """The fewest edges from a to every node, -1 for no node."""
    var d = List[Int](length=len(g.near), fill=-1)
    d[a] = 0
    var edge: List[Int] = [a]
    var far = 0
    while len(edge):
        far += 1
        var next = List[Int]()
        for x in edge:
            for y in g.near[x]:
                if d[y] < 0:
                    d[y] = far
                    next.append(y)
        edge = next^
    return d^


def census(T: Int) raises -> List[List[Int]]:
    """`[t][x]`: the nodes at time t, distance x from the walk at rest."""
    var g = merged_to(T)
    var out: List[List[Int]] = [[1]]
    var rest = 0  # the label [1 .. t] as a mask
    for t in range(1, T + 1):
        rest |= 1 << t
        var d = distances(g, rest)
        var row = List[Int]()
        for m in range(1 << t, 1 << (t + 1)):
            if d[m] < 0:
                continue
            var x = t - pop_count(m)  # the label [..] as a mask has one bit a jump
            if d[m] != 2 * x:
                raise Error("a distance other than twice the steps, at time " + String(t))
            while len(row) <= x:
                row.append(0)
            row[x] += 1
        out.append(row^)
    return out^


def main() raises:
    var args = argv()
    var T = atol(args[1]) if len(args) > 1 else 16
    var seen = census(T)

    var wide = 56.0
    var tall = 44.0
    var left = 80.0
    var top = 96.0
    var s = Scene()

    def px(x: Int) {imm left, imm wide} -> Float64:
        return left + wide * Float64(x)

    def py(t: Int) {imm top, imm tall} -> Float64:
        return top + tall * Float64(t)

    s.text(20, 28, "Spacetime of the unfolding: where a walk can be after t moves", 18, INK, "start", True)
    s.text(20, 52, "Across: steps taken, or half the distance from the walk that only jumps. Down: moves. Circles count nodes.", 12, INK, "start")
    var widest = 0
    var front = 0
    for t in range(T + 1):
        s.text(20, py(t) + 4, String("t = ", t), 11, INK, "start")
        s.line(px(0), py(t), px(T), py(t), INK, 0.4, "1 5", 0.3)
        widest = max(widest, len(seen[t]))
    # the light cone, the walk at rest and the farthest node of each time
    s.line(px(0), py(0), px(T), py(T), ORANGE, 1.4, "6 4")
    s.text(px(T) - 8, py(T) + 22, "light: one a move", 12, ORANGE, "end")
    s.line(px(0), py(0), px(0), py(T), ORANGE, 1.4)
    s.text(px(0) - 8, py(T) + 22, "at rest", 12, ORANGE, "start")
    for t in range(1, T + 1):
        var last = len(seen[t]) - 1
        s.line(px(front), py(t - 1), px(last), py(t), BLUE, 1.2)
        front = last
    for t in range(T + 1):
        for x in range(len(seen[t])):
            var n = seen[t][x]
            # the radius grows with the logarithm of the count
            var r = 2.5 + 1.4 * log(Float64(n))
            s.circle(px(x), py(t), r, BLUE, 1.4)
            s.text(px(x) + r + 2, py(t) - 4, String(n), 9, INK, "start")

    var foot = py(T) + 52
    var notes: List[String] = [
        "Blue line: the farthest node at each time. No node can pass the dashed line: a move is one step or one jump.",
        String("A node's place is read off its label: x = t minus the number of entries. Distances checked to t = ", T, "."),
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 12, INK, "start")
    save(s, "build/figures/spacetime.svg", Int(max(px(T) + 60, 760.0)), Int(foot + 48))
    for t in range(T + 1):
        var total = 0
        var mean = 0
        var mode = 0
        for x in range(len(seen[t])):
            total += seen[t][x]
            mean += x * seen[t][x]
            if seen[t][x] > seen[t][mode]:
                mode = x
        print("t =", t, ":", total, "nodes, farthest", len(seen[t]) - 1, ", most at", mode, ", mean", Float64(mean) / Float64(total))
