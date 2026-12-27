"""The union of walks that jump up a level (docs/higher-order.md, section 6).

    mojo run -I mojo mojo/draw_jumps.mojo
"""

from std.math import sqrt
from figures.scene import Scene, INK, ORANGE, BLUE
from figures.render import save
from figures.levels import Level, jump_union, list_text


def before(a: List[Int], b: List[Int], col: List[Int]) -> Bool:
    """Reading order: by depth, then by column."""
    var da = a[len(a) - 1]
    var db = b[len(b) - 1]
    return da < db or (da == db and col[0] < col[1])


def main() raises:
    var levels = jump_union(4)
    var edges: List[Int] = [0, 1, 8, 76]
    var sizes: List[Int] = [1, 2, 6, 30]
    for k in range(4):
        print("level", k + 1, ":", levels[k].size(), "nodes,", len(levels[k].tail), "arrows")
        if levels[k].size() != sizes[k] or len(levels[k].tail) != edges[k]:
            raise Error("not the union of all histories")

    var dx: List[Float64] = [90, 90, 150, 150]
    var dy: List[Float64] = [46, 56, 62, 66]
    var x = List[List[Float64]]()
    var y = List[List[Float64]]()
    var rank = List[List[Int]]()  # place in reading order
    var top = 90.0
    var width = 960.0
    var s = Scene()
    var tops = List[Float64]()
    for k in range(4):
        ref level = levels[k]
        var n = level.size()
        # a column is the prefix, placed in the reading order of the level above
        var col = List[Int]()
        var columns = 1
        for w in level.words:
            if k == 0:
                col.append(0)
                continue
            var prefix = w.copy()
            _ = prefix.pop()
            col.append(rank[k - 1][levels[k - 1].find(prefix)])
            columns = levels[k - 1].size()
        var order = List[Int](length=n, fill=0)
        var deepest = 0
        for a in range(n):
            deepest = max(deepest, level.words[a][k])
            for b in range(n):
                var pair: List[Int] = [col[b], col[a]]
                if before(level.words[b], level.words[a], pair):
                    order[a] += 1
        rank.append(order^)
        var xs = List[Float64]()
        var ys = List[Float64]()
        var left = width / 2 - dx[k] * Float64(columns - 1) / 2
        for a in range(n):
            xs.append(left + dx[k] * Float64(col[a]))
            ys.append(top + dy[k] * Float64(level.words[a][k]))
        x.append(xs^)
        y.append(ys^)
        tops.append(top)
        top += dy[k] * Float64(deepest) + 90

    # Max's walk, drawn over the rest
    var walk: List[List[Int]] = [[0], [0, 0], [0, 1], [0, 1, 0], [0, 1, 1]]

    for k in range(3):  # jumps x -> [x, 0]
        for a in range(levels[k].size()):
            var up = levels[k].words[a].copy()
            up.append(0)
            var b = levels[k + 1].find(up)
            if k < 2 or levels[k].words[a][k] == 0:
                s.edge(x[k][a], y[k][a], x[k + 1][b], y[k + 1][b], 5, BLUE, 0.8, 6.0, "", 0.6)
                continue
            # bow outwards, clear of the nodes below in the same column
            var side = -1.0 if x[k][a] < width / 2 else 1.0
            var cx = x[k][a] + side * 90
            var cy = (y[k][a] + y[k + 1][b]) / 2
            var x2 = x[k + 1][b]
            var y2 = y[k + 1][b]
            var n = sqrt((x2 - cx) * (x2 - cx) + (y2 - cy) * (y2 - cy))
            var ux = (x2 - cx) / n
            var uy = (y2 - cy) / n
            s.path(
                String("M ", x[k][a] + side * 5, " ", y[k][a], " Q ", cx, " ", cy, " ", x2 - 5 * ux, " ", y2 - 5 * uy),
                BLUE, 0.8, "", 0.6,
            )
            s.head(x2 - 5 * ux, y2 - 5 * uy, ux, uy, BLUE, 6.0)
    for k in range(4):
        for e in range(len(levels[k].tail)):
            var a = levels[k].tail[e]
            var b = levels[k].head[e]
            s.edge(x[k][a], y[k][a], x[k][b], y[k][b], 5, INK, 0.8, 5.0, "", 0.75)
    for i in range(len(walk) - 1):
        var ka = len(walk[i]) - 1
        var kb = len(walk[i + 1]) - 1
        var a = levels[ka].find(walk[i])
        var b = levels[kb].find(walk[i + 1])
        s.edge(x[ka][a], y[ka][a], x[kb][b], y[kb][b], 5, ORANGE, 2.4, 8.0)
    for k in range(4):
        for a in range(levels[k].size()):
            s.circle(x[k][a], y[k][a], 5, INK, 2.6 if k == 0 else 1.2)
            s.text(x[k][a] + 7, y[k][a] + 12, list_text(levels[k].words[a]), 9, INK, "start")
        s.text(20, tops[k] + 4, String("level ", k + 1), 12, INK, "start")
        s.text(20, tops[k] + 20, String(levels[k].size(), " nodes" if levels[k].size() > 1 else " node"), 10, INK, "start")

    s.text(20, 24, "All walks that jump up a level, merged by label (levels 1 to 4)", 16, INK, "start", True)
    s.text(20, 46, "Within a level: birth arrows, row = last depth, column = the node above it in the list.", 12, INK, "start")
    s.line(20, top - 40, 52, top - 40, BLUE, 1.2)
    s.text(60, top - 36, "jump: x to [x, 0], in place of a repeat", 12, INK, "start")
    s.line(20, top - 18, 52, top - 18, ORANGE, 2.4)
    s.text(60, top - 14, "your walk [0], [0, 0], [0, 1], [0, 1, 0], [0, 1, 1]", 12, INK, "start")
    save(s, "figures/higher/jumps.svg", Int(width) + 40, Int(top))
