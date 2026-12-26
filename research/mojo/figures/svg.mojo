"""A very small SVG writer with the palette of docs/conventions.md."""

from std.math import sqrt

comptime INK = "#848a93"
comptime ORANGE = "#d2691e"
comptime BLUE = "#2f81f7"
comptime PURPLE = "#a371f7"
comptime GREEN = "#2da44e"


def num(x: Float64) -> String:
    """x to one decimal, which is all a drawing needs."""
    var t = Int(x * 10 + (0.5 if x >= 0 else -0.5))
    var sign = "-" if t < 0 else ""
    var a = t if t >= 0 else -t
    return sign + String(a // 10) + "." + String(a % 10)


struct Svg(Movable):
    """Transparent background; nothing is filled except arrowheads."""

    var body: String

    def __init__(out self):
        self.body = String("")

    def circle(
        mut self,
        x: Float64,
        y: Float64,
        r: Float64,
        color: String = INK,
        width: Float64 = 1.2,
        dash: String = "",
    ):
        self.body += '<circle cx="' + num(x) + '" cy="' + num(y) + '" r="' + num(r)
        self.body += '" fill="none" stroke="' + color + '" stroke-width="' + num(width) + '"'
        if dash != "":
            self.body += ' stroke-dasharray="' + dash + '"'
        self.body += "/>\n"

    def path(
        mut self,
        d: String,
        color: String = INK,
        width: Float64 = 1.2,
        dash: String = "",
        opacity: Float64 = 1.0,
    ):
        self.body += '<path d="' + d + '" fill="none" stroke="' + color
        self.body += '" stroke-width="' + num(width) + '"'
        if dash != "":
            self.body += ' stroke-dasharray="' + dash + '"'
        if opacity < 1.0:
            self.body += ' stroke-opacity="' + String(opacity) + '"'
        self.body += "/>\n"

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
        var d = "M" + num(x1) + " " + num(y1) + "L" + num(x2) + " " + num(y2)
        self.path(d, color, width, dash, opacity)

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
        var bx = x - ux * size
        var by = y - uy * size
        var w = size * 0.45
        self.body += '<path d="M' + num(x) + " " + num(y)
        self.body += "L" + num(bx - uy * w) + " " + num(by + ux * w)
        self.body += "L" + num(bx + uy * w) + " " + num(by - ux * w)
        self.body += 'z" fill="' + color + '"/>\n'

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
        var ex = x2 - ux * r
        var ey = y2 - uy * r
        self.line(x1 + ux * r, y1 + uy * r, ex, ey, color, width, dash, opacity)
        if arrow > 0:
            self.head(ex, ey, ux, uy, color, arrow)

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
        self.body += '<text x="' + num(x) + '" y="' + num(y) + '" font-size="'
        self.body += String(size) + '" fill="' + color + '" text-anchor="' + anchor + '"'
        if bold:
            self.body += ' font-weight="600"'
        self.body += ">" + s + "</text>\n"

    def save(self, name: String, width: Int, height: Int) raises:
        var head = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 '
        head += String(width) + " " + String(height) + '" width="' + String(width)
        head += '" height="' + String(height) + '" font-family="sans-serif">\n'
        with open(name, "w") as f:
            f.write(head + self.body + "</svg>\n")
        print("wrote", name)
