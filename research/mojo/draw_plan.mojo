"""Figures of docs/plan.md: the map of the questions, and what a random walk
sees of the next graph (numbers from ../experiments/complexity.mojo).

Run from research/: mojo run -I mojo mojo/draw_plan.mojo
"""

from std.math import log2

from figures.scene import Scene, num, INK, ORANGE, BLUE, GREEN, PURPLE
from figures.render import save


def box(mut s: Scene, cx: Float64, cy: Float64, w: Float64, lines: List[String], color: String = INK):
    """A rounded box: a bold first line, then plain ones."""
    var h = 14.0 + 17.0 * Float64(len(lines))
    var x0 = cx - w / 2
    var x1 = cx + w / 2
    var y0 = cy - h / 2
    var y1 = cy + h / 2
    var r = 8.0
    s.path(
        "M" + num(x0 + r) + " " + num(y0) + "L" + num(x1 - r) + " " + num(y0)
        + "Q" + num(x1) + " " + num(y0) + " " + num(x1) + " " + num(y0 + r)
        + "L" + num(x1) + " " + num(y1 - r)
        + "Q" + num(x1) + " " + num(y1) + " " + num(x1 - r) + " " + num(y1)
        + "L" + num(x0 + r) + " " + num(y1)
        + "Q" + num(x0) + " " + num(y1) + " " + num(x0) + " " + num(y1 - r)
        + "L" + num(x0) + " " + num(y0 + r)
        + "Q" + num(x0) + " " + num(y0) + " " + num(x0 + r) + " " + num(y0) + " z",
        color,
        1.6,
    )
    for i in range(len(lines)):
        s.text(cx, y0 + 20.0 + 17.0 * Float64(i), lines[i], 14 if i == 0 else 12, color if i == 0 else INK, "middle", i == 0)


def arrow(mut s: Scene, x1: Float64, y1: Float64, x2: Float64, y2: Float64, color: String = INK):
    var dx = x2 - x1
    var dy = y2 - y1
    var length = (dx * dx + dy * dy) ** 0.5
    s.line(x1, y1, x2, y2, color, 1.3)
    s.head(x2, y2, dx / length, dy / length, color, 8)


def question_map() raises:
    var s = Scene()
    box(s, 450, 45, 300, ["the rule U(G, r)", "from one vertex: what emerges?"], ORANGE)
    var xs = [120.0, 340.0, 560.0, 780.0]
    box(s, xs[0], 185, 190, ["order and birth", "which edge makes which?", "does the order matter?"], BLUE)
    box(s, xs[1], 185, 190, ["walks and motion", "where does chance go?", "when do two walks meet?"], BLUE)
    box(s, xs[2], 185, 190, ["shape and algebra", "what is preserved?", "can one step be computed?"], BLUE)
    box(s, xs[3], 185, 190, ["other rules", "what else starts from", "nothing and grows?"], BLUE)
    for i in range(4):
        arrow(s, 450 + (xs[i] - 450) * 0.3, 70, xs[i], 150)
    box(s, 450, 340, 360, ["what is complex here?", "more than growth: structured and", "not predictable without building it"], PURPLE)
    for i in range(4):
        arrow(s, xs[i], 220, 450 + (xs[i] - 450) * 0.36, 303)
    box(s, 140, 450, 230, ["notation", "one line for every rule"], GREEN)
    box(s, 760, 450, 230, ["published work", "which theorem already applies?"], GREEN)
    arrow(s, 255, 440, 350, 377, GREEN)
    arrow(s, 645, 440, 550, 377, GREEN)
    s.text(450, 455, "arrows: feeds into", 12, INK)
    save(s, "figures/plan/map.svg", 900, 485)


def walk_sees() raises:
    """The log2 of the size of G_(k+1) against the entropy of the node where a
    uniform walk on G_k ends."""
    var s = Scene()
    var size: List[Float64] = [1.0, 2.32, 3.58, 5.88, 10.22, 19.11]
    var origin: List[Float64] = [0.0, 1.50, 2.44, 3.43, 4.36, 5.26]
    var leaf: List[Float64] = [0.0, 1.50, 2.17, 2.30, 2.32, 2.33]
    var x0 = 70.0
    var y0 = 330.0
    var dx = 80.0
    var dy = 13.0
    s.text(20, 26, "A random walk on G_k sees little of G_(k+1)", 14, INK, "start", True)
    for t in range(0, 21, 5):
        var y = y0 - dy * Float64(t)
        s.line(x0, y, x0 + dx * 5 + 20, y, INK, 0.6, "", 0.45)
        s.text(x0 - 12, y + 4, String(t), 12, INK, "end")
    s.text(x0 - 30, y0 - dy * 20 - 16, "bits", 12, INK, "start")
    for k in range(6):
        s.text(x0 + 10 + dx * Float64(k), y0 + 20, String(k + 1), 12)
    s.text(x0 + 10 + dx * 2.5, y0 + 40, "step k", 12)

    def series(values: List[Float64], color: String) {imm x0, imm y0, imm dx, imm dy, mut s}:
        for k in range(6):
            var x = x0 + 10 + dx * Float64(k)
            var y = y0 - dy * values[k]
            if k > 0:
                s.line(x - dx, y0 - dy * values[k - 1], x, y, color, 2.0)
            s.circle(x, y, 3.0, color, 1.8)

    series(size, ORANGE)
    series(origin, BLUE)
    series(leaf, GREEN)
    var right = x0 + dx * 5 + 30
    s.text(right, y0 - dy * size[5] + 4, "size: log2 of the nodes of G_(k+1), 0^w", 12, ORANGE, "start")
    s.text(right, y0 - dy * origin[5] + 4, "walk entropy, 0^w", 12, BLUE, "start")
    s.text(right, y0 - dy * leaf[5] + 4, "walk entropy, 01^w", 12, GREEN, "start")
    save(s, "figures/plan/walk-entropy.svg", 760, 385)


def main() raises:
    question_map()
    walk_sees()
