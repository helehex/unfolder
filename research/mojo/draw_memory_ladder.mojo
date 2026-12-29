"""Figure of docs/other-rules/memory-ladder.md.

Run from research/:

    mojo run -I mojo mojo/draw_memory_ladder.mojo
"""

from figures.scene import Scene, INK, ORANGE, BLUE
from figures.render import save


def panel(mut s: Scene, x0: Float64, title: String, walks: List[List[Int]], colors: List[String]) raises:
    """Closed walks on the path a - b - c, one arrow a step, numbered in order.
    Each direction of an edge bows to its own side."""
    var gap = 120.0
    var y = 130.0
    var r = 11.0
    var names: List[String] = ["a", "b", "c"]
    s.text(x0 + gap, 56, title, 13, INK, "middle", True)
    for w in range(len(walks)):
        ref walk = walks[w]
        for i in range(len(walk) - 1):
            var u = walk[i]
            var v = walk[i + 1]
            var right = v > u
            var x1 = x0 + gap * Float64(u)
            var x2 = x0 + gap * Float64(v)
            var bow = -30.0 if right else 30.0
            var side = 1.0 if right else -1.0
            s.path(
                "M " + String(x1 + side * 8) + " " + String(y + bow / 4) + " Q " + String((x1 + x2) / 2) + " "
                + String(y + 1.6 * bow) + " " + String(x2 - side * 10) + " " + String(y + bow / 3),
                colors[w], 1.6,
            )
            s.head(x2 - side * 10, y + bow / 3, side * 0.71, -0.71 if bow > 0 else 0.71, colors[w], 7.0)
            s.text((x1 + x2) / 2, y + bow + (-6.0 if right else 14.0), String(i + 1), 11, colors[w])
    for u in range(3):
        s.circle(x0 + gap * Float64(u), y, r, INK, 1.4)
        s.label(x0 + gap * Float64(u), y, names[u], r)


def main() raises:
    var s = Scene()
    s.text(20, 24, "Two walks through b swap their ways out and become one", 15, INK, "start", True)
    var apart: List[List[Int]] = [[0, 1, 0], [2, 1, 2]]
    var one: List[List[Int]] = [[0, 1, 2, 1, 0]]
    var two: List[String] = [ORANGE, BLUE]
    var ink: List[String] = [INK]
    panel(s, 40, "aba and cbc, apart", apart, two)
    panel(s, 390, "abcba, one walk", one, ink)
    s.line(335, 70, 335, 180, INK, 0.8, "2 4", 0.6)
    s.text(20, 210, "Arrows give the walking order. Both sides use every step of the edges once; only the runs of three", 11, INK, "start")
    s.text(20, 226, "differ: aba, cbc become abc, cba. The new ones were unused, as they join the two walks.", 11, INK, "start")
    save(s, "figures/memories/exchange.svg", 670, 240)
