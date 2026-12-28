"""A spacetime diagram of the total unfolding (docs/total-unfolding.md).

    mojo run -I mojo mojo/draw_spacetime.mojo       # 16 moves, about 90 s
    mojo run -I mojo mojo/draw_spacetime.mojo 14    # a few seconds

A move is a step or a jump, never back in either, so those are taken as the two
directions of light: with s steps and k jumps, down is s + k, the moves made,
across is s - k, and the interval from [] is tau^2 = s k. This interval is a
proposal: the merge is not a flat lattice. A node has k the number of entries of
its label and s the last entry less k.

In the merge, 2s is the distance from [1, .., t] to a node of time t (fewest
edges), proved by hand in the note ("Steps as space") and checked here, node by
node. Written to build/figures/spacetime.svg.
"""

from std.bit import pop_count
from std.math import log, sqrt
from std.sys import argv

from figures.scene import Scene, INK, BLUE, ORANGE, GREEN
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
    """`[t][s]`: the nodes at time t that s steps lead to."""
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

    var unit = 40.0  # one move down, or one of steps - jumps across
    var top = 108.0
    var middle = 70.0 + unit * Float64(T)  # no steps less jumps
    var s = Scene()

    def px(across: Float64) {imm middle, imm unit} -> Float64:
        return middle + unit * across

    def py(t: Float64) {imm top, imm unit} -> Float64:
        return top + unit * t

    var farthest = 0
    for t in range(T + 1):
        farthest = max(farthest, len(seen[t]) - 1)
    var right = px(Float64(T))
    var end = Float64(T)

    s.text(20, 28, "Spacetime of the unfolding: interval from [] is the square root of steps times jumps", 18, INK, "start", True)
    s.text(20, 52, "Down: moves (steps + jumps). Across: steps - jumps. Circles count the nodes there.", 12, INK, "start")
    for t in range(T + 1):
        s.text(20, py(Float64(t)) + 4, String("t = ", t), 11, INK, "start")
        s.line(px(-Float64(t)), py(Float64(t)), px(Float64(t)), py(Float64(t)), INK, 0.4, "1 5", 0.3)
    # light: all jumps on one side, all steps on the other
    s.line(px(0), py(0), px(-end), py(end), ORANGE, 1.4, "6 4")
    s.line(px(0), py(0), px(end), py(end), ORANGE, 1.4, "6 4")
    s.text(px(-end), py(end) + 24, "light: jumps only", 12, ORANGE, "start")
    s.text(right, py(end) + 24, "light: steps only", 12, ORANGE, "end")
    s.line(px(0), py(0), px(0), py(end), ORANGE, 0.8, "", 0.6)
    s.text(px(0), py(end) + 24, "at rest", 12, ORANGE, "middle")
    # equal intervals: t^2 = across^2 + 4 tau^2
    var tau = 2
    while 2 * tau < T:
        var reach = sqrt(end * end - Float64(4 * tau * tau))
        var parts = 64
        var last = -reach
        for i in range(1, parts + 1):
            var next = -reach + 2 * reach * Float64(i) / Float64(parts)
            s.line(
                px(last), py(sqrt(last * last + Float64(4 * tau * tau))),
                px(next), py(sqrt(next * next + Float64(4 * tau * tau))),
                GREEN, 1.0, "", 0.8,
            )
            last = next
        s.text(px(reach) + 4, py(end) - 4, String("τ = ", tau), 11, GREEN, "start")
        tau += 2
    var front = 0
    for t in range(1, T + 1):
        var last = len(seen[t]) - 1
        s.line(px(Float64(2 * front - t + 1)), py(Float64(t - 1)), px(Float64(2 * last - t)), py(Float64(t)), BLUE, 1.2)
        front = last
    for t in range(T + 1):
        for x in range(len(seen[t])):
            var n = seen[t][x]
            var across = Float64(2 * x - t)
            # the radius grows with the logarithm of the count
            var r = 2.5 + 1.4 * log(Float64(n))
            s.circle(px(across), py(Float64(t)), r, BLUE, 1.4)
            s.text(px(across) + r + 2, py(Float64(t)) - 4, String(n), 9, INK, "start")

    var foot = py(end) + 56
    var notes: List[String] = [
        "Green: the places at one interval from []. Blue line: the node with the most steps at each time.",
        "s = steps and k = jumps are read off a label: k entries, the last one s + k. The merged picture, to t = " + String(T) + ".",
    ]
    for i in range(len(notes)):
        s.text(20, foot + 20 * Float64(i), notes[i], 12, INK, "start")
    save(s, "build/figures/spacetime.svg", Int(right + 90), Int(foot + 48))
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
