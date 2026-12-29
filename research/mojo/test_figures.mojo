"""Checks of the drawing layers.

Run: mojo run -I mojo mojo/test_figures.mojo
"""

from unfolding.history import history
from figures.layout import lex_order, span_order, span, spring, max_span, row_height, columns, grazes
from figures.scene import segments, label_size, NODE
from figures.tikz import escape
from figures.draw_history import Style, draw_history


def check(ok: Bool, what: String) raises:
    if not ok:
        raise Error("failed: " + what)


def main() raises:
    var roots: List[String] = ["0", "00", "011", "0110"]
    var h = history(roots)
    ref g = h[4]
    check(g.size() == 49 and len(g.tail) == 65, "G5 has 49 nodes and 65 edges")

    var colex = List[Int]()
    for c in range(g.width()):
        colex.append(c)
    for rank in [lex_order(g), span_order(g)]:
        var seen = List[Bool](length=g.width(), fill=False)
        for c in rank:
            seen[c] = True
        for c in seen:
            check(c, "an order is a permutation of the columns")
    check(span(g, span_order(g)) <= span(g, colex), "span order is no longer than colex")

    # Rows as tall as `row_height` says keep every edge off the other nodes.
    for k in range(1, len(h)):
        for rank in [lex_order(h[k]), span_order(h[k])]:
            var dy = row_height(max_span(h[k], rank), 34.0, 7.0)
            var q = columns(h[k], rank, 34.0, max(dy, 1.0))
            check(grazes(h[k], q, 7.0) == 0, "no edge passes through another node")
    var rank = lex_order(g)
    check(grazes(g, columns(g, rank, 34.0, 12.0), 7.0) > 0, "with flat rows some do")

    var p = spring(g, 40.0, 20.0)
    check(len(p.x) == g.size() and p.width > 0, "spring places every node")

    # The origin is a path end; a stay at the root of a step is not.
    ref g2 = h[1]
    check(g2.alive[0] and not g2.alive[1], "G2: the origin is alive, the stay is dead")
    var dead = 0
    for a in h[2].alive:
        if not a:
            dead += 1
    check(dead > 0 and h[2].alive[0], "G3 has dead nodes and a live origin")

    var seg = segments("M1.0 2.0l3.0 -4.0h1.0Q0.0 0.0 6.0 6.0z")
    check(len(seg) == 5 and seg[1].p[0] == 4.0 and seg[1].p[1] == -2.0, "path data")
    check(escape("a_b · ℓ") == "a\\_b $\\cdot$ $\\ell$", "escaping")

    # One size of node, whatever the length of the name in it.
    check(label_size("0", NODE) > label_size("01100", NODE), "longer names, smaller text")
    check(0.556 * 5 * label_size("01100", NODE) <= 2 * NODE, "five letters fit")

    var picture = draw_history(h, roots, Style())
    check(picture.width > 0 and len(picture.scene.items) > 100, "a picture")
    print("figures: all checks passed")
