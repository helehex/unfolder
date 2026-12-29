"""Figure of docs/paths/window.md: the independent set I of the core of G6 of 0^w and its
neighbours N(I), counted by depth d (the last letter of the word).

Run from research/: mojo run -I mojo mojo/draw_core.mojo
"""

from figures.scene import Scene, INK, ORANGE, BLUE
from figures.render import save
from unfolding.graph import unfold
from unfolding.histories import stationary
from unfolding.hall import hall_set, surplus
from core_pendant import core_and_pendants


def f(x: Int) -> Float64:
    return Float64(x)


def main() raises:
    var words = List[String]()
    var res = stationary(6, words)
    ref g = res[0]
    var core = core_and_pendants(g)
    var in_i = hall_set(g, core.inside)
    var is_n = List[Bool](length=g.size(), fill=False)
    for v in range(g.size()):
        if in_i[v]:
            for w in g.adj[v]:
                if core.inside[w]:
                    is_n[w] = True
    var per_i = List[Int](length=26, fill=0)
    var per_n = List[Int](length=26, fill=0)
    for v in range(g.size()):
        var parts = words[v].split(".")
        var d = Int(String(parts[len(parts) - 1]))
        if in_i[v]:
            per_i[d] += 1
        elif is_n[v]:
            per_n[d] += 1
    var x0 = 60.0
    var yb = 270.0
    var sx = 20.0
    var sy = 10.0
    var s = Scene()
    s.text(30, 24, "Core of G6 of 0^w: the independent set I and its neighbours N(I), by depth", 14, INK, "start", True)
    s.line(x0, yb, x0 + 25 * sx, yb, INK, 1.2)
    s.line(x0, yb, x0, yb - 20 * sy, INK, 1.2)
    for t in range(0, 21, 5):
        s.text(x0 - 8, yb - f(t) * sy + 4, String(t), 12, INK, "end")
    for t in range(0, 26, 5):
        s.text(x0 + f(t) * sx, yb + 18, String(t), 12)
    s.text(x0 + 12.5 * sx, yb + 38, "d: the last letter of the word, which is the distance from the origin", 12)
    s.circle(x0 + 330, 48, 5, ORANGE, 2.0)
    s.text(x0 + 342, 52, "nodes of I (335)", 12, INK, "start")
    s.circle(x0 + 330, 68, 5, BLUE, 2.0)
    s.text(x0 + 342, 72, "nodes of N(I) (249)", 12, INK, "start")
    var px = -1.0
    var pyn = -1.0
    var pyi = -1.0
    for d in range(26):
        var x = x0 + f(d) * sx
        var yi = yb - f(per_i[d]) * sy
        var yn = yb - f(per_n[d]) * sy
        if px >= 0:
            s.line(px, pyi, x, yi, ORANGE, 1.0, "", 0.6)
            s.line(px, pyn, x, yn, BLUE, 1.0, "", 0.6)
        px = x
        pyi = yi
        pyn = yn
    for d in range(26):
        var x = x0 + f(d) * sx
        s.circle(x, yb - f(per_i[d]) * sy, 3.2, ORANGE, 1.6)
        s.circle(x, yb - f(per_n[d]) * sy, 3.2, BLUE, 1.6)
    save(s, "figures/core/profile.svg", 640, 340)
