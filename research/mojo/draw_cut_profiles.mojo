"""The figure of docs/hardness/shortcut.md, part 3: the longest path l(u, d) down columns of the cut.

Run from research/: mojo run -I mojo mojo/draw_cut_profiles.mojo      (writes figures/shortcut/profiles.svg)

Four columns u of G5 (0^w), each a column of the cut G6 of the unfolding lattice. Two rise and fall
by 2 inside the column, so l is not monotone along the last coordinate.
"""

from figures.scene import Scene, INK, ORANGE, BLUE, GREEN, PURPLE
from figures.render import save


def f(x: Int) -> Float64:
    return Float64(x)


def main() raises:
    var picked: List[String] = ["0.0.0.1.1", "0.0.1.2.2", "0.0.2.2.2", "0.0.2.3.3"]
    var colours: List[String] = [BLUE, ORANGE, GREEN, PURPLE]
    var text = String("")
    with open("lengths/g6-stationary.txt", "r") as file:
        text = file.read()
    var x0 = 70.0
    var yb = 300.0
    var sx = 17.0
    var sy = 24.0
    var low = 485
    var s = Scene()
    s.text(30, 26, "G6 of 0^w: longest path l(u, d) down four columns u of G5", 14, INK, "start", True)
    s.line(x0, yb, x0 + 27 * sx, yb, INK, 1.2)
    s.line(x0, yb, x0, yb - 9 * sy, INK, 1.2)
    for t in range(486, 495, 2):
        s.text(x0 - 8, yb - f(t - low) * sy + 4, String(t), 12, INK, "end")
    for t in range(0, 27, 5):
        s.text(x0 + f(t) * sx, yb + 18, String(t), 12)
    s.text(x0 + 13 * sx, yb + 38, "d: last coordinate, the distance from the origin", 12)
    for k in range(len(picked)):
        s.circle(x0 + 330, 56 + 20.0 * f(k), 5, colours[k], 2.0)
        s.text(x0 + 342, 60 + 20.0 * f(k), picked[k], 12, INK, "start")
        # one parity at a time: the odd d and the even d are two curves a step apart
        var rows = List[List[Int]]()
        for line in text.split("\n"):
            var parts = line.split(" ")
            if len(parts) < 3 or line.startswith("#"):
                continue
            var word = String(parts[0])
            var cut = word.rfind(".").value()
            if String(word[byte = :cut]) != picked[k]:
                continue
            rows.append([Int(String(word[byte = cut + 1 :])), Int(String(parts[1]))])
        for start in range(2):
            var px = -1.0
            var py = -1.0
            for r in rows:
                if r[0] % 2 != start:
                    continue
                var x = x0 + f(r[0]) * sx
                var y = yb - f(r[1] - low) * sy
                if px >= 0:
                    s.line(px, py, x, y, colours[k], 1.0, "", 0.6)
                px = x
                py = y
                s.circle(x, y, 3.2, colours[k], 1.6)
    save(s, "figures/shortcut/profiles.svg", 640, 360)
