"""Writes a Scene. TikZ is the source of every drawing; rendering is a second step.

`write_source` writes only the TikZ. `save` is for a figure that a note shows:
`figures/a/b.svg` gets its source in `figures/tex/a/b.tex`, and LaTeX runs only
when that source changes or the SVG is missing. A scene too large for pdflatex
still gets its source, and its SVG is written directly from the Scene.
"""

from std.os import makedirs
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


def write_source(scene: Scene, path: String, width: Int, height: Int) raises:
    """Writes the TikZ and renders nothing. `path` ends in .tex."""
    _safe(path)
    if not path.endswith(".tex"):
        raise Error("the output name must end in .tex: " + path)
    # `save` takes a source there to mean that its SVG is up to date.
    if path.startswith("figures/"):
        raise Error("a figure under figures/ is saved with its SVG: name it .svg")
    _write(path, tikz(scene, width, height))
    print("wrote", path)


def save(scene: Scene, name: String, width: Int, height: Int) raises:
    """Writes `name`, an SVG path ending in .svg, and its TikZ source."""
    _safe(name)
    if not name.endswith(".svg"):
        raise Error("the output name must end in .svg: " + name)
    var stem = String(name[byte = 0 : name.byte_length() - 4])
    var source = stem + ".tex"
    if stem.startswith("figures/"):
        source = "figures/tex/" + String(source[byte = 8 :])

    var text = tikz(scene, width, height)
    if exists(source) and exists(name) and _read(source) == text:
        print("unchanged", name)
        return

    if len(scene.items) > MOST_ITEMS or max(width, height) > MOST_BP:
        _write(name, svg(scene, width, height))
        _write(source, text)
        print("wrote", name, "and", source, "(SVG written directly: too large for pdflatex)")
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
