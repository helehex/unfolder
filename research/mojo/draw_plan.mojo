"""Figures of docs/plan.md and docs/complexity.md: the rules placed by growth and
by how they can be checked, and what a random walk sees of the next graph
(numbers from ../experiments/complexity.mojo).

Run from research/: mojo run -I mojo mojo/draw_plan.mojo
"""

from std.math import log2

from figures.scene import Scene, num, INK, ORANGE, BLUE, GREEN, PURPLE
from figures.render import save


def entry(mut s: Scene, x: Float64, y: Float64, name: String, detail: String, color: String = INK):
    """One rule: a dot, its name, and what is known of it."""
    s.circle(x, y - 4, 4.0, color, 2.0)
    s.text(x + 14, y, name, 14, color, "start", True)
    s.text(x + 14, y + 17, detail, 12, INK, "start")


def axes() raises:
    """Rules placed by how fast they grow and whether a node can be checked from
    its word without building the graph."""
    var s = Scene()
    var left = 190.0
    var mid = 540.0
    var right = 890.0
    var tops: List[Float64] = [70.0, 140.0, 350.0, 520.0]
    s.text((left + mid) / 2, 30, "a quick check is known", 14, INK, "middle", True)
    s.text((left + mid) / 2, 50, "in time polynomial in the word", 12, INK)
    s.text((mid + right) / 2, 30, "no quick check known", 14, INK, "middle", True)
    s.text((mid + right) / 2, 50, "the obvious way is to build the graph", 12, INK)
    for y in tops:
        s.line(20, y, right, y, INK, 1.0, "", 0.45)
    s.line(left, 16, left, tops[3], INK, 1.0, "", 0.45)
    s.line(mid, 16, mid, tops[3], INK, 1.0, "", 0.45)
    s.text(20, 101, "infinite", 14, INK, "start", True)
    s.text(20, 119, "from G2 on", 12, INK, "start")
    s.text(20, 237, "doubly", 14, INK, "start", True)
    s.text(20, 255, "exponential", 14, INK, "start", True)
    s.text(20, 273, "in the step k", 12, INK, "start")
    s.text(20, 427, "at most", 14, INK, "start", True)
    s.text(20, 445, "exponential", 14, INK, "start", True)

    entry(s, left + 25, 101, "walks never stop", "no memory")
    entry(s, left + 25, 237, "repeated directed edge", "c is about 0.973 (always-origin history)", BLUE)
    entry(s, mid + 25, 180, "repeated edge", "trails")
    entry(s, mid + 25, 237, "repeated vertex", "the current rule, c below 0.15", ORANGE)
    entry(s, mid + 25, 294, "repeated run of 3 vertices", "and any longer window")
    entry(s, left + 25, 375, "one memory for all walks", "Pell numbers", PURPLE)
    entry(s, left + 25, 420, "arrows kept", "binomial trees, Catalan numbers")
    entry(s, left + 25, 465, "no merging", "trees of (3^(k-1)+1)/2 nodes")
    s.text((mid + right) / 2, 432, "empty", 14, INK, "middle", True)
    s.text((mid + right) / 2, 450, "is slow but opaque possible?", 12, INK)
    s.text(20, 545, "c = lim log2 |G_k| / 2^k. Blue and orange differ only in what counts as the repeat.", 12, INK, "start")
    save(s, "figures/plan/axes.svg", 910, 562)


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
    axes()
    walk_sees()
