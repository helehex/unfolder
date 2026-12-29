"""The figure of docs/paths/window.md, "Other histories": longest path against size, and the
spread of the column levels, over the sixth graphs with at most 450 nodes.

Run from research/: mojo run -I mojo mojo/draw_histories.mojo      (writes figures/core/histories.svg)
"""

from figures.render import save
from figures.scene import Scene, INK, BLUE, ORANGE


def main() raises:
    var nodes = List[Int]()
    var longest = List[Int]()
    var spread = List[Int](length=8, fill=0)
    with open("lengths/g6-histories.txt", "r") as f:
        for line in f.read().split("\n"):
            if line and not line.startswith("#"):
                var p = line.split(" ")
                nodes.append(atol(p[1]))
                longest.append(atol(p[2]))
                spread[atol(p[3])] += 1

    var s = Scene()
    s.text(24, 26, "The 177 histories with at most 450 nodes in G6", 14, INK, "start", True)

    # longest path found against the number of nodes, both from 300 and 100
    var x0 = 70.0
    var floor = 330.0
    var sx = 2.4
    var sy = 2.6
    s.text(x0 + 180, 54, "longest path found, by nodes of G6", 13)
    s.line(x0, floor, x0 + 160 * sx, floor, INK, 1.2)
    s.line(x0, floor, x0, floor - 100 * sy, INK, 1.2)
    for n in range(300, 461, 40):
        s.text(x0 + Float64(n - 300) * sx, floor + 18, String(n), 12)
    for l in range(100, 201, 20):
        s.text(x0 - 8, floor - Float64(l - 100) * sy + 4, String(l), 12, INK, "end")
    for slope in [375, 430]:
        var a = Float64(300 * slope) / 1000.0
        var b = Float64(450 * slope) / 1000.0
        s.line(x0, floor - (a - 100) * sy, x0 + 150 * sx, floor - (b - 100) * sy, ORANGE, 1.0, "5 4")
        s.text(x0 + 154 * sx, floor - (b - 100) * sy + 4, "0." + String(slope) + " n", 12, ORANGE, "start")
    for i in range(len(nodes)):
        s.circle(x0 + Float64(nodes[i] - 300) * sx, floor - Float64(longest[i] - 100) * sy, 2.2, BLUE, 1.0)

    # how many histories have each spread of levels over the live columns
    var hx = 560.0
    s.text(hx + 100, 54, "spread of live column levels", 13)
    s.line(hx, floor, hx + 6 * 34, floor, INK, 1.2)
    for k in range(1, 6):
        var x = hx + Float64(k) * 34 - 17
        var h = Float64(spread[k]) * 2.6
        s.line(x, floor, x, floor - h, BLUE, 18.0)
        s.text(x, floor - h - 8, String(spread[k]), 12)
        s.text(x, floor + 18, String(k), 12)
    s.text(24, floor + 52, "lengths are of paths found by search: lower bounds. Spread: largest level minus smallest.", 13, INK, "start")
    save(s, "figures/core/histories.svg", 800, 400)
