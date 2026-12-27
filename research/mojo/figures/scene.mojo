"""A drawing as a list of primitives, independent of the output format.

Coordinates are in big points with y running down. `tikz.mojo` and `svg.mojo`
write a Scene out; `render.mojo` chooses between them and runs LaTeX.
"""

from std.math import sqrt

comptime INK = "#848a93"
comptime ORANGE = "#d2691e"
comptime BLUE = "#2f81f7"
comptime PURPLE = "#a371f7"
comptime GREEN = "#2da44e"

comptime NODE = 11.0
"""The radius of a node that carries a name. One size across a picture: a longer
name gets smaller text, never a bigger node."""


comptime SMALL = 5.0
"""The radius of a node whose name is set beside it."""


def label_size(label: String, r: Float64) -> Float64:
    """The largest text, up to 11, that fits inside a node of radius r."""
    var glyphs = max(1, label.count_codepoints())
    return min(11.0, (2 * r - 3) / (0.556 * Float64(glyphs)))


comptime CIRCLE = 0
comptime PATH = 1
comptime EDGE = 2
comptime HEAD = 3
comptime TEXT = 4


@fieldwise_init
struct Item(Copyable, Movable):
    var kind: Int
    var x1: Float64
    var y1: Float64
    var x2: Float64
    """EDGE: the tip. CIRCLE: the radius. HEAD: the unit direction (x2, y2)."""
    var y2: Float64
    var width: Float64
    var size: Float64
    """Arrowhead length, or font size."""
    var color: String
    var dash: String
    """SVG dash array: "on off"."""
    var opacity: Float64
    var text: String
    """PATH: the data (M L l h v C Q z). TEXT: the words."""
    var anchor: String
    var bold: Bool


def num(x: Float64) -> String:
    """x to one decimal, which is all a drawing needs."""
    var t = Int(x * 10 + (0.5 if x >= 0 else -0.5))
    var sign = "-" if t < 0 else ""
    var a = t if t >= 0 else -t
    return sign + String(a // 10) + "." + String(a % 10)


struct Scene(Movable):
    var items: List[Item]

    def __init__(out self):
        self.items = List[Item]()

    def _add(
        mut self,
        kind: Int,
        x1: Float64,
        y1: Float64,
        x2: Float64,
        y2: Float64,
        color: String,
        width: Float64 = 1.2,
        size: Float64 = 0.0,
        dash: String = "",
        opacity: Float64 = 1.0,
        text: String = "",
        anchor: String = "middle",
        bold: Bool = False,
    ):
        self.items.append(
            Item(kind, x1, y1, x2, y2, width, size, color, dash, opacity, text, anchor, bold)
        )

    def circle(
        mut self,
        x: Float64,
        y: Float64,
        r: Float64,
        color: String = INK,
        width: Float64 = 1.2,
        dash: String = "",
        dead: Bool = False,
    ):
        """A node. A dead one, where only lassos end, is dashed."""
        # A thick ring grows outwards, so that it does not cover the name.
        var out = max(0.0, width - 2.0) / 2
        var pattern = dash
        if dead:
            pattern = "4 3" if r >= 8 else ("2.5 2" if r >= 4 else "1.6 1.4")
        self._add(CIRCLE, x, y, r + out, 0, color, width, 0, pattern)

    def dead_key(
        mut self,
        x: Float64,
        y: Float64,
        words: String = "dead: only lassos end there",
        size: Int = 13,
    ):
        """The legend entry for dashed nodes, on the text line at height y."""
        self.circle(x + 8, y - 4, 8, INK, 1.4, "", True)
        self.text(x + 22, y, words, size, INK, "start")

    def path(
        mut self,
        d: String,
        color: String = INK,
        width: Float64 = 1.2,
        dash: String = "",
        opacity: Float64 = 1.0,
    ):
        self._add(PATH, 0, 0, 0, 0, color, width, 0, dash, opacity, d)

    def line(
        mut self,
        x1: Float64,
        y1: Float64,
        x2: Float64,
        y2: Float64,
        color: String = INK,
        width: Float64 = 1.2,
        dash: String = "",
        opacity: Float64 = 1.0,
    ):
        self._add(EDGE, x1, y1, x2, y2, color, width, 0, dash, opacity)

    def head(
        mut self,
        x: Float64,
        y: Float64,
        ux: Float64,
        uy: Float64,
        color: String,
        size: Float64,
    ):
        """An arrowhead with its tip at (x, y), pointing along (ux, uy)."""
        self._add(HEAD, x, y, ux, uy, color, 0, size)

    def edge(
        mut self,
        x1: Float64,
        y1: Float64,
        x2: Float64,
        y2: Float64,
        r: Float64,
        color: String = INK,
        width: Float64 = 1.2,
        arrow: Float64 = 8.0,
        dash: String = "",
        opacity: Float64 = 1.0,
    ):
        """A straight edge from rim to rim of two circles of radius r."""
        var dx = x2 - x1
        var dy = y2 - y1
        var n = sqrt(dx * dx + dy * dy)
        var ux = dx / n
        var uy = dy / n
        self._add(
            EDGE, x1 + ux * r, y1 + uy * r, x2 - ux * r, y2 - uy * r,
            color, width, arrow, dash, opacity,
        )

    def label(
        mut self,
        x: Float64,
        y: Float64,
        s: String,
        r: Float64 = NODE,
        color: String = INK,
    ):
        """A name centred in the node of radius r at (x, y)."""
        var size = label_size(s, r)
        self._add(TEXT, x, y + 0.36 * size, 0, 0, color, 0, size, "", 1.0, s)

    def name(mut self, x: Float64, y: Float64, s: String, color: String = INK, size: Int = 9):
        """A node's list of times, set beside the small node at (x, y)."""
        self.text(x + SMALL + 2, y - SMALL, s, size, color, "start")

    def text(
        mut self,
        x: Float64,
        y: Float64,
        s: String,
        size: Int = 13,
        color: String = INK,
        anchor: String = "middle",
        bold: Bool = False,
    ):
        self._add(TEXT, x, y, 0, 0, color, 0, Float64(size), "", 1.0, s, anchor, bold)


@fieldwise_init
struct Segment(Copyable, Movable):
    """One command of path data, with absolute coordinates."""

    var command: String
    """M, L, C (cubic) or Z."""
    var p: List[Float64]


def segments(d: String) raises -> List[Segment]:
    """Parses path data. Quadratic curves come back as cubics."""
    var commands = List[String]()
    var numbers = List[List[Float64]]()
    var token = String("")
    for c in d.codepoint_slices():
        var ch = String(c)
        var letter = ch == "M" or ch == "L" or ch == "l" or ch == "h" or ch == "v" or ch == "C" or ch == "Q" or ch == "z"
        var space = ch == " " or ch == ","
        var minus = ch == "-" and token != ""
        if (letter or space or minus) and token != "":
            numbers[len(numbers) - 1].append(atof(token))
            token = String("")
        if letter:
            commands.append(ch)
            numbers.append(List[Float64]())
        elif not space:
            token += ch
    if token != "":
        numbers[len(numbers) - 1].append(atof(token))

    var out = List[Segment]()
    var x = 0.0
    var y = 0.0
    for i in range(len(commands)):
        var c = commands[i]
        ref n = numbers[i]
        if c == "z":
            out.append(Segment("Z", List[Float64]()))
            continue
        if c == "M" or c == "L":
            x = n[0]
            y = n[1]
            out.append(Segment(c, [x, y]))
        elif c == "l" or c == "h" or c == "v":
            if c != "v":
                x += n[0]
            if c != "h":
                y += n[1 if c == "l" else 0]
            out.append(Segment("L", [x, y]))
        elif c == "C":
            out.append(Segment("C", n.copy()))
            x = n[4]
            y = n[5]
        else:
            var cx = n[0]
            var cy = n[1]
            var ex = n[2]
            var ey = n[3]
            out.append(Segment("C", [
                x + 2 * (cx - x) / 3, y + 2 * (cy - y) / 3,
                ex + 2 * (cx - ex) / 3, ey + 2 * (cy - ey) / 3, ex, ey,
            ]))
            x = ex
            y = ey
    return out^
