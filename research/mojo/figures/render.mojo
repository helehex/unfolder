"""Saves a Scene: TikZ source next to the figures, and SVG made from it.

`figures/a/b.svg` gets its source in `figures/tex/a/b.tex`. LaTeX runs only when
that source changes or the SVG is missing. A scene too large for TeX is written
straight to SVG, and no source is kept.
"""

from std.os import makedirs, remove
from std.os.path import exists
from std.subprocess import run

from figures.scene import Scene
from figures.svg import svg
from figures.tikz import tikz

comptime MOST_ITEMS = 20000
"""Beyond this TeX is slow or runs out of memory."""
comptime MOST_BP = 14000
"""TeX dimensions stop near 16000 bp."""


def _safe(path: String) raises:
    """The path goes into a shell command."""
    for c in path.codepoint_slices():
        var ch = String(c)
        var ok = ch == "/" or ch == "." or ch == "-" or ch == "_"
        ok = ok or (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9")
        if not ok:
            raise Error("use only letters, digits and / . - _ in the output name: " + path)


def _sh(command: String) raises:
    var result = run(command + " >/dev/null 2>&1; echo $?")
    if String(result.strip()) != "0":
        raise Error("command failed (" + String(result.strip()) + "): " + command)


def _folder(path: String) -> String:
    var parts = path.split("/")
    var out = String("")
    for i in range(len(parts) - 1):
        out += String(parts[i]) + "/"
    return out


def _read(path: String) raises -> String:
    with open(path, "r") as f:
        return f.read()


def _write(path: String, text: String) raises:
    var folder = _folder(path)
    if folder != "" and not exists(folder):
        makedirs(folder, exist_ok=True)
    with open(path, "w") as f:
        f.write(text)


def save(scene: Scene, name: String, width: Int, height: Int) raises:
    """Writes `name`, an SVG path ending in .svg, and its TikZ source."""
    _safe(name)
    if not name.endswith(".svg"):
        raise Error("the output name must end in .svg: " + name)
    var stem = String(name[byte = 0 : name.byte_length() - 4])
    var source = stem + ".tex"
    if stem.startswith("figures/"):
        source = "figures/tex/" + String(source[byte = 8 :])

    if len(scene.items) > MOST_ITEMS or max(width, height) > MOST_BP:
        _write(name, svg(scene, width, height))
        if exists(source):
            remove(source)
        print("wrote", name, "(direct SVG: too large for TeX)")
        return

    var text = tikz(scene, width, height)
    if exists(source) and exists(name) and _read(source) == text:
        print("unchanged", name)
        return

    var build = String("build/tex/" + stem.replace("/", "_"))
    makedirs(build, exist_ok=True)
    _write(build + "/figure.tex", text)
    _sh("pdflatex -interaction=batchmode -halt-on-error -output-directory=" + build + " " + build + "/figure.tex")
    var folder = _folder(name)
    if folder != "" and not exists(folder):
        makedirs(folder, exist_ok=True)
    _sh("pdftocairo -svg " + build + "/figure.pdf " + name)
    # pdftocairo gives the size in points; in pixels the drawing keeps its scale.
    var drawn = _read(name)
    drawn = drawn.replace('width="' + String(width) + 'pt" height="' + String(height) + 'pt"', 'width="' + String(width) + '" height="' + String(height) + '"')
    _write(name, drawn)
    # Saved last, so that a failed run is tried again.
    _write(source, text)
    print("wrote", name, "from", source)
