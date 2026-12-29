"""The figure of docs/rule/lattice.md, "Causality with no stopping rule": a walk
whose birth lines do not cause it.

    mojo run -I mojo mojo/draw_free.mojo
"""

from figures.render import save
from figures.scene import Scene, INK, BLUE, ORANGE

comptime R = 17.0


def main() raises:
    var s = Scene()
    s.text(20, 24, "With no stopping rule, birth lines are not enough", 14, INK, "start", True)
    # nodes of G3 by their labels: position across, time down
    var names: List[String] = ["[12]", "[13]", "[14]", "[23]"]
    var x: List[Float64] = [130, 130, 130, 250]
    var y: List[Float64] = [80, 160, 240, 160]

    def edge(a: Int, b: Int, colour: String, dash: String, words: String, dx: Float64) {mut s, imm x, imm y}:
        s.edge(x[a], y[a], x[b], y[b], R, colour, 2.2, 8.0, dash)
        var anchor = "start" if dx > 0 else "end"
        s.text((x[a] + x[b]) / 2 + dx, (y[a] + y[b]) / 2, words, 11, colour, anchor)

    edge(0, 3, ORANGE, "", "move 4", 10.0)
    edge(3, 2, ORANGE, "", "move 5", 10.0)
    edge(1, 2, ORANGE, "", "move 6", -10.0)
    edge(0, 1, BLUE, "6 4", "needed", -10.0)
    for i in range(4):
        s.circle(x[i], y[i], R, INK, 1.4)
        s.label(x[i], y[i], names[i], R, INK)
    var notes: List[String] = [
        "The walk [] [1] [12] [123] [234] [145] [136].",
        "Orange: the edges of G3 its last three moves walk, arrows down in time.",
        "Move 6 walks an edge that starts at [13], which no orange edge reaches from above.",
        "Blue: the edge that makes [13]. It is on no birth line.",
    ]
    for i in range(len(notes)):
        s.text(20, 280 + 16 * Float64(i), notes[i], 11, INK, "start")
    save(s, "figures/lattice/free-past.svg", 400, 350)
