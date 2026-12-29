"""The figure of docs/paths/window.md, "Column levels": G5 with every node marked by the
level of its column in G6.

Run from research/: mojo run -I mojo mojo/draw_levels.mojo      (writes figures/core/levels.svg)
"""

from figures.layout import columns, row_height, max_span, span_order
from figures.render import save
from figures.scene import Scene, INK, ORANGE, BLUE, GREEN, PURPLE
from unfolding.graph import path_lengths
from unfolding.histories import stationary
from unfolding.history import history
from unfolding.levels import Table, column_level, own_depths


def main() raises:
    var words = List[String]()
    var five = stationary(5, words)
    var own = path_lengths(five[0], 0)
    var table = Table("lengths/g6-stationary.txt")
    var level = Dict[String, Int]()
    for u in range(five[0].size()):
        level[words[u]] = column_level(table, words[u], own_depths(own[u]))

    var roots: List[String] = ["0", "00", "000", "0000"]
    var h = history(roots)
    ref g = h[4]
    var colours: List[String] = [ORANGE, BLUE, GREEN, PURPLE]
    var r = 10.0
    var dx = 66.0
    var rank = span_order(g)
    var dy = max(62.0, row_height(max_span(g, rank), dx, r + 3))
    var p = columns(g, rank, dx, dy)
    var ox = 40.0
    var oy = 64.0

    var s = Scene()
    s.text(24, 24, "G5 of 0^w: the level of each column of G6", 14, INK, "start", True)
    for e in range(len(g.tail)):
        var a = g.tail[e]
        var b = g.head[e]
        s.edge(ox + p.x[a], oy + p.y[a], ox + p.x[b], oy + p.y[b], r, INK, 1.0, 6.0, "", 0.6)
    for v in range(g.size()):
        var name = String(g.words[v][0])
        for i in range(1, len(g.words[v])):
            name += "." + String(g.words[v][i])
        var l = level[name]
        var colour = colours[l - 486] if v else String(INK)
        s.circle(ox + p.x[v], oy + p.y[v], r, colour, 2.4 if v else 1.2, "", not g.alive[v])
        if v:
            s.label(ox + p.x[v], oy + p.y[v], String(l), r, colour)

    var y = oy + p.height + 44
    for k in range(4):
        var x = 40.0 + 90.0 * Float64(k)
        s.circle(x, y - 4, 7, colours[k], 2.4)
        s.text(x + 14, y, String(486 + k), 13, INK, "start")
    s.dead_key(420, y)
    s.text(24, y + 26, "level: the usual longest path to (u, d) over d in D(u); the column's other depths are one more", 13, INK, "start")
    s.text(24, y + 45, "rows: distance from the origin; arrows: birth arrows", 13, INK, "start")
    save(s, "figures/core/levels.svg", Int(max(p.width + 80, 700.0)), Int(y + 70))
