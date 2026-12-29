"""The causal graph made one event at a time: the events made, open and still
waiting once the first two have happened (docs/rule/causal.md, "One event at a
time").

    mojo run -I mojo mojo/draw_open.mojo
"""

from figures.render import save
from figures.scene import Scene, INK, BLUE, ORANGE
from unfolding.causal import Causal

comptime WIDTH = 560
comptime HEIGHT = 300
comptime HALF_W = 46.0
comptime HALF_H = 20.0


def main() raises:
    var q = Causal()
    q.every(4)
    var at = Dict[String, Int]()
    for i in range(len(q.events)):
        var pair = q.names(i)
        at[(pair[0] + pair[1]).replace(" ", "")] = i

    # causes above effects
    var shown: List[String] = ["[][1]", "[1][2]", "[1][1,2]", "[1,2][2,3]", "[1,2][1,3]", "[1,2][1,2,3]"]
    var x: List[Float64] = [280, 150, 410, 150, 310, 470]
    var y: List[Float64] = [40, 130, 130, 230, 230, 230]
    var made = List[Bool](length=len(q.events), fill=False)
    made[0] = True  # [], the vertex of G1
    made[at["[][1]"]] = True
    made[at["[1][1,2]"]] = True
    var open = q.enabled(made)
    for name in shown:
        if name not in at:
            for key in at:
                print(key)
            raise Error("no event " + name)

    var s = Scene()

    def arrow(mut s: Scene, a: Int, b: Int, color: String) {imm}:
        s.edge(x[a], y[a] + HALF_H, x[b], y[b] - HALF_H, 0, color, 1.2, 6.0, "")

    for b in range(len(shown)):
        var e = at[shown[b]]
        for a in range(len(shown)):
            var f = at[shown[a]]
            if q.events[e].walked == f and q.events[e].level > q.events[f].level and not q.events[e].jump:
                arrow(s, a, b, BLUE if a == 1 else INK)
            elif f in q.tips(e):
                arrow(s, a, b, INK)

    for k in range(len(shown)):
        var e = at[shown[k]]
        var color = ORANGE if made[e] else (BLUE if e in open else INK)
        var l = x[k] - HALF_W
        var r = x[k] + HALF_W
        var t = y[k] - HALF_H
        var b = y[k] + HALF_H
        s.path(
            String("M ", l, " ", t, " L ", r, " ", t, " L ", r, " ", b, " L ", l, " ", b, " L ", l, " ", t),
            color, 2.0 if made[e] else 1.2, "7 4" if q.events[e].jump else "",
        )
        var names = q.names(e)
        s.text(x[k], y[k] + 4, String(names[0].replace(" ", ""), " ", names[1].replace(" ", "")), 11, color)

    s.text(16, 282, "orange: made", 12, ORANGE, "start")
    s.text(140, 282, "blue: open", 12, BLUE, "start")
    s.text(250, 282, "grey: waits on [1][2]", 12, INK, "start")
    s.text(544, 282, "dashed: jump. Causes above.", 12, INK, "end")
    save(s, "figures/causal/open.svg", WIDTH, HEIGHT)
