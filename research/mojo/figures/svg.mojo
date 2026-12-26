"""Writes a Scene straight to SVG, for drawings too large for TeX."""

from figures.scene import Scene, Item, num, CIRCLE, PATH, EDGE, HEAD, TEXT


def _stroke(it: Item) -> String:
    var s = ' fill="none" stroke="' + it.color + '" stroke-width="' + num(it.width) + '"'
    if it.dash != "":
        s += ' stroke-dasharray="' + it.dash + '"'
    if it.opacity < 1.0:
        s += ' stroke-opacity="' + String(it.opacity) + '"'
    return s


def _head(x: Float64, y: Float64, ux: Float64, uy: Float64, color: String, size: Float64) -> String:
    var bx = x - ux * size
    var by = y - uy * size
    var w = size * 0.45
    var s = '<path d="M' + num(x) + " " + num(y)
    s += "L" + num(bx - uy * w) + " " + num(by + ux * w)
    s += "L" + num(bx + uy * w) + " " + num(by - ux * w)
    return s + 'z" fill="' + color + '"/>\n'


def svg(scene: Scene, width: Int, height: Int) -> String:
    from std.math import sqrt

    var out = String('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ')
    out += String(width) + " " + String(height) + '" width="' + String(width)
    out += '" height="' + String(height) + '" font-family="sans-serif">\n'
    for it in scene.items:
        if it.kind == CIRCLE:
            out += '<circle cx="' + num(it.x1) + '" cy="' + num(it.y1) + '" r="' + num(it.x2) + '"' + _stroke(it) + "/>\n"
        elif it.kind == PATH:
            out += '<path d="' + it.text + '"' + _stroke(it) + "/>\n"
        elif it.kind == EDGE:
            out += '<path d="M' + num(it.x1) + " " + num(it.y1) + "L" + num(it.x2) + " " + num(it.y2) + '"' + _stroke(it) + "/>\n"
            if it.size > 0:
                var dx = it.x2 - it.x1
                var dy = it.y2 - it.y1
                var n = sqrt(dx * dx + dy * dy)
                out += _head(it.x2, it.y2, dx / n, dy / n, it.color, it.size)
        elif it.kind == HEAD:
            out += _head(it.x1, it.y1, it.x2, it.y2, it.color, it.size)
        elif it.kind == TEXT:
            out += '<text x="' + num(it.x1) + '" y="' + num(it.y1) + '" font-size="' + String(Int(it.size))
            out += '" fill="' + it.color + '" text-anchor="' + it.anchor + '"'
            if it.bold:
                out += ' font-weight="600"'
            out += ">" + it.text.replace("&", "&amp;").replace("<", "&lt;") + "</text>\n"
    return out + "</svg>\n"
