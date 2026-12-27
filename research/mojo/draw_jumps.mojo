"""The union of walks that jump up, in time (docs/higher-order.md, section 6).

    mojo run -I mojo mojo/draw_jumps.mojo

Down is time, so every arrow goes exactly one row down. Levels stand side by
side; within a level a column holds the labels with the same prefix.
"""

from figures.scene import Scene, INK, ORANGE, BLUE
from figures.render import save
from figures.levels import Level, jump_union, list_text


def figure(levels: List[Level], depth: Int, wide: Float64, path: String) raises:
    var tall = 58.0
    var top = 96.0
    var x = List[List[Float64]]()
    var y = List[List[Float64]]()
    var order = List[List[Int]]()  # place in reading order: time, then column
    var heads = List[Float64]()  # the middle of each level
    var left = 90.0
    var deepest = 0
    for k in range(depth):
        ref level = levels[k]
        var col = List[Int]()
        var columns = 1
        for w in level.words:
            if k == 0:
                col.append(0)
                continue
            var prefix = w.copy()
            _ = prefix.pop()
            col.append(order[k - 1][levels[k - 1].find(prefix)])
            columns = levels[k - 1].size()
        var rank = List[Int]()
        var xs = List[Float64]()
        var ys = List[Float64]()
        for a in range(level.size()):
            var t = level.words[a][k]
            deepest = max(deepest, t)
            var before = 0
            for b in range(level.size()):
                var s = level.words[b][k]
                if s < t or (s == t and col[b] < col[a]):
                    before += 1
            rank.append(before)
            xs.append(left + wide * Float64(col[a]))
            ys.append(top + tall * Float64(t))
        order.append(rank^)
        x.append(xs^)
        y.append(ys^)
        heads.append(left + wide * Float64(columns - 1) / 2)
        left += wide * Float64(columns - 1) + 130

    var s = Scene()
    var width = left - 40
    var foot = top + tall * Float64(deepest) + 36
    s.text(20, 24, "All walks that jump up, merged by label. Down is time.", 16, INK, "start", True)
    for t in range(deepest + 1):
        s.line(60, top + tall * Float64(t), width, top + tall * Float64(t), INK, 0.4, "1 5", 0.35)
        s.text(20, top + tall * Float64(t) + 4, String("t = ", t), 11, INK, "start")
    for k in range(depth):
        s.text(heads[k], 56, String("length ", k + 1), 12)
        s.text(heads[k], 72, String(levels[k].size(), " node" if k == 0 else " nodes"), 10)

    for k in range(depth - 1):
        for e in range(len(levels[k].from_)):
            var a = levels[k].from_[e]
            var b = levels[k].to[e]
            s.edge(x[k][a], y[k][a], x[k + 1][b], y[k + 1][b], 5, BLUE, 0.8, 6.0, "", 0.55)
    for k in range(depth):
        for e in range(len(levels[k].tail)):
            var a = levels[k].tail[e]
            var b = levels[k].head[e]
            s.edge(x[k][a], y[k][a], x[k][b], y[k][b], 5, INK, 0.8, 5.0, "", 0.75)

    var walk: List[List[Int]] = [[0], [0, 1], [0, 2], [0, 2, 3], [0, 2, 4]]
    for i in range(len(walk) - 1):
        var ka = len(walk[i]) - 1
        var kb = len(walk[i + 1]) - 1
        var a = levels[ka].find(walk[i])
        var b = levels[kb].find(walk[i + 1])
        var found = False
        var tails = levels[ka].from_.copy() if kb > ka else levels[ka].tail.copy()
        var ends = levels[ka].to.copy() if kb > ka else levels[ka].head.copy()
        for e in range(len(tails)):
            if tails[e] == a and ends[e] == b:
                found = True
        if not found:
            raise Error("the example walk uses an arrow that is not there")
        s.edge(x[ka][a], y[ka][a], x[kb][b], y[kb][b], 5, ORANGE, 2.4, 8.0)
    for k in range(depth):
        for a in range(levels[k].size()):
            s.circle(x[k][a], y[k][a], 5, INK, 2.6 if k == 0 else 1.2)
            s.text(x[k][a] + 7, y[k][a] - 5, list_text(levels[k].words[a]), 8, INK, "start")

    s.line(20, foot, 52, foot, INK, 1.0)
    s.text(60, foot + 4, "a step along the graph", 12, INK, "start")
    s.line(20, foot + 20, 52, foot + 20, BLUE, 1.2)
    s.text(60, foot + 24, "a jump, in place of a repeat", 12, INK, "start")
    s.line(20, foot + 40, 52, foot + 40, ORANGE, 2.4)
    s.text(60, foot + 44, "your walk", 12, INK, "start")
    save(s, path, Int(max(width + 30, 520.0)), Int(foot + 60))


def main() raises:
    var levels = jump_union(4)
    var sizes: List[Int] = [1, 2, 7, 41]
    for k in range(4):
        print("length", k + 1, ":", levels[k].size(), "nodes,", len(levels[k].tail), "arrows")
        if levels[k].size() != sizes[k]:
            raise Error("sizes changed")
    figure(levels, 3, 120, "figures/higher/jumps.svg")
    figure(levels, 4, 96, "figures/higher/jumps4.svg")
