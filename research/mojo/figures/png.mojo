"""PNG copies of figures, and the check that they are transparent.

Needs `rsvg-convert` (librsvg2-bin) and ImageMagick's `convert`.
"""

from std.subprocess import run


def _sh(command: String) raises -> String:
    """Runs a command and returns what it printed. Raises if it failed."""
    var out = String(run("{ " + command + "; } 2>&1; printf '\\n%s' $?").strip())
    var lines = out.split("\n")
    var status = String(lines[len(lines) - 1])
    var text = String("")
    for i in range(len(lines) - 1):
        text += String(lines[i]) + "\n"
    if status != "0":
        raise Error("command failed: " + command + "\n" + text)
    return String(text.strip())


def _quote(path: String) raises -> String:
    if "'" in path:
        raise Error("no quotes in file names: " + path)
    return "'" + path + "'"


def render_png(source: String, target: String, scale: Int = 2) raises:
    """Draws an SVG as a PNG. No background is added."""
    _ = _sh("rsvg-convert -z " + String(scale) + " -o " + _quote(target) + " " + _quote(source))


def opaque_corners(image: String) raises -> Int:
    """How many of the four corners of a PNG or SVG are not fully transparent.

    A background covers the corners; the drawings leave a margin there.
    """
    var shown = image
    if image.endswith(".svg"):
        shown = "build/corners.png"
        _ = _sh("mkdir -p build")
        render_png(image, shown, 1)
    var spots: List[String] = ["NorthWest", "NorthEast", "SouthWest", "SouthEast"]
    var bad = 0
    for spot in spots:
        var alpha = _sh(
            "convert " + _quote(shown) + " -alpha set -gravity " + spot
            + " -crop 1x1+0+0 +repage -format '%[fx:a]' info:"
        )
        if alpha != "0":
            bad += 1
    return bad
