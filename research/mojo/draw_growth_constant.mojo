"""The figures of docs/growth/growth-constant.md. The paths are the ones
check_squaring.mojo checks.

Run from research/: mojo run -I mojo mojo/draw_growth_constant.mojo
"""

from figures.scene import Scene, num, INK, ORANGE, BLUE, PURPLE, GREEN
from figures.render import save
from check_squaring import Walk, spend, target, depth


comptime M = 72
comptime H = 36
comptime U = 9.0


def px(x: Int) -> Float64:
    return 20 + U * Float64(x)


def py(y: Int) -> Float64:
    return 40 + U * Float64(H - y)


def frame(mut s: Scene):
    """The lattice, as one dot for every third node."""
    for x in range(M + 1):
        for y in range(H + 1):
            if (x + y) % 2 == 0 and y % 3 == 0:
                s.circle(px(x), py(y), 0.6, INK, 0.6)


def draw(mut s: Scene, w: Walk, color: String, width: Float64):
    var d = "M " + num(px(w.x[0])) + " " + num(py(w.y[0]))
    for i in range(1, len(w.x)):
        d += " L " + num(px(w.x[i])) + " " + num(py(w.y[i]))
    s.path(d, color, width)


def mark(mut s: Scene, x: Int, y: Int, name: String, color: String):
    s.circle(px(x), py(y), 5.0, color, 2.4)
    s.text(px(x) + 9, py(y) - 6, name, 14, color, "start", True)


def squaring() raises:
    var s = Scene()
    frame(s)
    var z_x = 50
    var z_y = 12
    var path = spend(M, H, z_x, z_y, 24, 16, 14)
    draw(s, path, BLUE, 1.6)
    mark(s, z_x, z_y, "z", INK)
    mark(s, 24, 16, "v", ORANGE)
    s.text(px(0), 24, "one path from z to v: each tooth can be made shorter or longer by itself", 14, INK, "start")
    save(s, "figures/growth-constant/spend.svg", 690, 380)

    var q = Scene()
    frame(q)
    draw(q, target(M, H, z_x), ORANGE, 1.6)
    mark(q, z_x, z_y, "z", INK)
    q.text(px(0), 24, "the path q of end nodes v: it rides high over the column of z", 14, INK, "start")
    save(q, "figures/growth-constant/target.svg", 690, 380)


def at(c: Float64) -> Float64:
    return 250 + c * 3200


def four(c: Float64) -> String:
    """A number in [0, 1) to four decimals."""
    var n = String(Int(c * 10000 + 0.5) + 10000)
    return "0." + String(n[byte = 1 : 5])


def bar(mut s: Scene, row: Int, low: Float64, high: Float64, name: String, color: String, open_left: Bool = False):
    var y = 30 + 34 * Float64(row)
    s.line(at(low), y, at(high), y, color, 7.0)
    s.text(10, y + 4, name, 13, INK, "start")
    s.text(at(high) + 8, y + 4, four(high), 12, color, "start")
    if not open_left:
        s.text(at(low) - 8, y + 4, four(low), 12, color, "end")


def bounds() raises:
    var s = Scene()
    bar(s, 0, 0.0196, 0.1614, "every history", INK)
    bar(s, 1, 0.1219, 0.1455, "roots: origin, 6 times", BLUE)
    bar(s, 2, 0.0196, 0.1157, "another choice of 7 roots", ORANGE)
    bar(s, 3, 0.0816, 0.0928, "no stays, from the origin", PURPLE)
    var axis = 170.0
    s.line(at(0), axis, at(0.17), axis, INK, 1.2)
    for i in range(5):
        var c = 0.04 * Float64(i)
        s.line(at(c), axis, at(c), axis + 6, INK, 1.2)
        var names: List[String] = ["0", "0.04", "0.08", "0.12", "0.16"]
        s.text(at(c), axis + 20, names[i], 12)
    s.line(at(0.119), 30, at(0.119), axis, GREEN, 1.2, "4 3")
    s.text(at(0.119), 18, "0.119 separates two histories", 12, GREEN)
    s.text(at(0.08), axis + 40, "c, the limit of log2 |G_k| / 2^k", 13)
    save(s, "figures/growth-constant/bounds.svg", 830, 220)


def main() raises:
    squaring()
    bounds()
