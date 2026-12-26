"""Exports one figure as a transparent PNG, the only way to make a shared copy.

From research/:

    mojo run -I mojo mojo/export_png.mojo figures/limit/x.svg /path/to/x.png [scale]

Writes nothing if the result would have an opaque background.
"""

from std.os import remove, makedirs
from std.os.path import exists
from std.subprocess import run
from std.sys import argv

from figures.png import render_png, opaque_corners


def main() raises:
    var args = argv()
    if len(args) < 3:
        raise Error("usage: export_png.mojo figure.svg out.png [scale]")
    var source = String(args[1])
    var target = String(args[2])
    var scale = Int(String(args[3])) if len(args) > 3 else 2
    if not source.endswith(".svg") or not target.endswith(".png"):
        raise Error("give an SVG and a name ending in .png")
    if not exists(source):
        raise Error("no such figure: " + source)
    makedirs("build", exist_ok=True)
    var draft = String("build/export.png")
    render_png(source, draft, scale)
    if opaque_corners(draft) > 0:
        remove(draft)
        raise Error("not exported: " + source + " has an opaque background")
    render_png(source, target, scale)
    print("wrote", target, "(transparent)")
