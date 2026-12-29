"""Figures of docs/plan.md and docs/hardness/complexity.md: the rules placed by growth and
by how they can be checked, what a random walk sees of the next graph
(numbers from ../experiments/complexity.mojo), and what a typical place of a
history graph looks like (../experiments/local_limit.mojo).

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


def bulk() raises:
    """What U does to a place far from the ends of its length sets: G times the
    line of lengths, and a dead stay leaf on every node."""
    var s = Scene()
    var r = 6.0
    s.text(20, 26, "Far from the shortest and longest walks, U only copies the graph along time", 14, INK, "start", True)
    var gx: List[Float64] = [50.0, 100.0, 150.0]
    var names: List[String] = ["a", "b", "c"]
    for i in range(2):
        s.edge(gx[i], 180, gx[i + 1], 180, r, INK, 1.2, 0.0)
    for i in range(3):
        s.circle(gx[i], 180, r)
        s.text(gx[i], 202, names[i], 12)
    s.text(100, 150, "a piece of G", 12)

    var x: List[Float64] = [300.0, 420.0, 540.0]
    var top = 80.0
    var dy = 55.0
    for i in range(3):
        s.text(x[i], 56, names[i], 12)
    for row in range(5):
        var y = top + dy * Float64(row)
        s.text(240, y + 4, "d" if row == 0 else "d+" + String(row), 12, INK, "end")
        for i in range(3):
            if (i + row) % 2 != 0:
                continue
            s.circle(x[i], y, r)
            if row < 4:
                for j in [i - 1, i + 1]:
                    if j >= 0 and j < 3:
                        s.edge(x[i], y, x[j], y + dy, r, INK, 1.2, 7.0)
                s.edge(x[i], y, x[i] - 34, y + dy * 0.62, r, ORANGE, 1.2, 7.0)
                s.circle(x[i] - 34, y + dy * 0.62, r, ORANGE, 1.4, "", True)
    s.text(600, 140, "degree in the next graph:", 12, INK, "start")
    s.text(600, 160, "2 (degree in G) + 1", 12, INK, "start", True)
    s.text(600, 200, "one stay leaf per node,", 12, ORANGE, "start")
    s.text(600, 220, "so half the nodes are dead", 12, ORANGE, "start")
    save(s, "figures/plan/bulk.svg", 780, 325)


def degree_law() raises:
    """The share of nodes of G_k with degree 1, 3, 7, 15 along 0^w, against
    1/2, 1/4, 1/8, 1/16 (numbers from ../experiments/local_limit.mojo)."""
    var s = Scene()
    var one: List[Float64] = [1.0, 0.6, 0.4167, 0.4746, 0.4929, 0.4998]
    var three: List[Float64] = [0.0, 0.2, 0.3333, 0.2203, 0.2422, 0.2461]
    var seven: List[Float64] = [0.0, 0.0, 0.0, 0.0508, 0.0942, 0.1203]
    var fifteen: List[Float64] = [0.0, 0.0, 0.0, 0.0, 0.0143, 0.0465]
    var x0 = 70.0
    var y0 = 330.0
    var dx = 80.0
    var dy = 280.0
    s.text(20, 26, "The degree of a random node of G_k, 0^w", 14, INK, "start", True)
    var limits: List[Float64] = [0.5, 0.25, 0.125, 0.0625]
    var shown: List[String] = ["1/2", "1/4", "1/8", "1/16"]
    s.line(x0, y0, x0 + dx * 5 + 20, y0, INK, 0.8)
    for i in range(4):
        var y = y0 - dy * limits[i]
        s.line(x0, y, x0 + dx * 5 + 20, y, INK, 0.8, "4 3", 0.6)
        s.text(x0 - 12, y + 4, shown[i], 12, INK, "end")
    s.text(x0 - 12, y0 - dy + 4, "1", 12, INK, "end")
    for k in range(6):
        s.text(x0 + 10 + dx * Float64(k), y0 + 20, String(k + 2), 12)
    s.text(x0 + 10 + dx * 2.5, y0 + 40, "step k", 12)

    def series(values: List[Float64], color: String) {imm x0, imm y0, imm dx, imm dy, mut s}:
        for k in range(6):
            var x = x0 + 10 + dx * Float64(k)
            var y = y0 - dy * values[k]
            if k > 0:
                s.line(x - dx, y0 - dy * values[k - 1], x, y, color, 2.0)
            s.circle(x, y, 3.0, color, 1.8)

    series(one, ORANGE)
    series(three, BLUE)
    series(seven, GREEN)
    series(fifteen, PURPLE)
    var right = x0 + dx * 5 + 30
    s.text(right, y0 - dy * one[5] + 4, "degree 1 (stay leaves)", 12, ORANGE, "start")
    s.text(right, y0 - dy * three[5] + 4, "degree 3", 12, BLUE, "start")
    s.text(right, y0 - dy * seven[5] + 4, "degree 7", 12, GREEN, "start")
    s.text(right, y0 - dy * fifteen[5] + 4, "degree 15", 12, PURPLE, "start")
    s.text(20, 395, "Dashed: the limit 2^-(j+1) for degree 2^(j+1) - 1, proved if the length sets are full.", 12, INK, "start")
    save(s, "figures/plan/degree-law.svg", 660, 412)


def main() raises:
    bulk()
    degree_law()
    axes()
    walk_sees()
