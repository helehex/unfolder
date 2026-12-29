"""The square of G4 that the birth lines of a walk do not close
(docs/rule/causal.md, "Minimal enablings"; check_birth_lines.mojo).

    mojo run -I mojo mojo/draw_detour.mojo
"""

from figures.render import save
from figures.scene import Scene, INK, ORANGE, BLUE

comptime R = 5.0


def main() raises:
    var s = Scene()
    s.text(20, 24, "A square of G4: three sides walked, the fourth needed", 15, INK, "start", True)
    # depth down from the root: r; a and c; b
    var x: List[Float64] = [280, 140, 280, 420]
    var y: List[Float64] = [80, 180, 280, 180]
    var names: List[String] = ["r = [1,2,3]", "a = [2,3,4]", "b = [1,2,5]", "c = [1,3,4]"]
    for d in range(3):
        var at = 80 + 100 * Float64(d)
        s.line(90, at, 500, at, INK, 0.6, "1 5", 0.3)
        s.text(20, at + 4, String("depth ", d), 12, INK, "start")

    # each edge along its birth arrow, from the smaller label
    def edge(from_: Int, to: Int, color: String, dash: String, words: String, left: Bool) {mut s, imm x, imm y}:
        s.edge(x[from_], y[from_], x[to], y[to], R + 3, color, 2.2, 9.0, dash)
        var mx = (x[from_] + x[to]) / 2
        var my = (y[from_] + y[to]) / 2
        s.text(mx + (-10.0 if left else 10.0), my + (-4.0 if my < 180 else 14.0), words, 12, color, "end" if left else "start")

    edge(0, 1, ORANGE, "", "move 5", True)
    edge(2, 1, ORANGE, "", "move 6", True)
    edge(2, 3, ORANGE, "", "move 8", False)
    edge(0, 3, BLUE, "6 4", "needed", False)
    for i in range(4):
        s.circle(x[i], y[i], R, INK, 1.6)
    s.text(x[0], y[0] - 12, names[0], 12)
    s.text(x[1] - 10, y[1] + 4, names[1], 12, INK, "end")
    s.text(x[2], y[2] + 22, names[2], 12)
    s.text(x[3] + 10, y[3] + 4, names[3], 12, INK, "start")

    var notes: List[String] = [
        "Orange: the shadows of the walk's moves in G4 (drop one or two last entries of a label).",
        "Move 8 walks the edge of G5 born at depth 1 over c, so c must be one step from r.",
        "Blue: the side that says so. No move of the walk has it as a shadow.",
        "Arrows point at birth.",
    ]
    for i in range(len(notes)):
        s.text(20, 332 + 19 * Float64(i), notes[i], 12, INK, "start")
    save(s, "figures/causal/detour.svg", 540, 400)
