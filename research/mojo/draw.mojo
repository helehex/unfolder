"""Draws any history.

Run from research/, naming the root of each step:

    mojo run -I mojo mojo/draw.mojo 0 00 011 0110

That unfolds G1 about 0, G2 about 00, and so on, and writes the TikZ to
build/history/0-00-011-0110.tex. Nothing is rendered unless asked:

    --png                           a transparent PNG in build/history/, for chat
    --svg                           a figure for a note: figures/history/...svg,
                                    with its TikZ in figures/tex/history/
    --out name.tex|.png|.svg        the same three, at a path you choose

    --order colex|lex|span|spring   where the columns go (default colex)
    --colour copy|birth|none        what edge colour means (default copy)
    --labels none|birth|signature   edge labels (default none)
    --size auto|named|small         named nodes are all one size, with smaller
                                    text for longer names; small ones are dots
                                    named by column heading and depth (auto:
                                    small past 80 nodes or 6 letters)
    --scale X                       stretch the spacing, for example 1.5
    --words                         name nodes by depth words, not lists of times
    --names auto|on|off             names inside the nodes
    --no-dead                       do not dash the nodes where only lassos end
    --no-arrows
    --next NODE                     outline the next root of the last graph
    --from K                        draw from G K on
    --store DIR                     where computed length sets are kept (default
                                    store; "" recomputes everything)
"""

from std.sys import argv
from std.subprocess import run

from unfolding.history import Step, history
from figures.draw_history import Style, draw_history
from figures.layout import ORDERS
from figures.render import save, write_source
from figures.png import render_png, opaque_corners


def one_of(flag: String, value: String, choices: String) raises -> String:
    for c in choices.split(", "):
        if String(c) == value:
            return value
    raise Error(flag + " takes one of: " + choices)


def main() raises:
    var args = argv()
    var style = Style()
    var roots = List[String]()
    var out = String("")
    var kind = String(".tex")
    var store = String("store")
    var i = 1
    while i < len(args):
        var a = String(args[i])
        if not a.startswith("--"):
            roots.append(a)
        elif a == "--no-dead":
            style.dead = False
        elif a == "--words":
            style.words = True
        elif a == "--no-arrows":
            style.arrows = False
        elif a == "--png" or a == "--svg":
            kind = ".png" if a == "--png" else ".svg"
        else:
            if i + 1 >= len(args):
                raise Error(a + " needs a value")
            var v = String(args[i + 1])
            i += 1
            if a == "--order":
                style.order = one_of(a, v, ORDERS)
            elif a == "--colour":
                style.colour = one_of(a, v, "copy, birth, none")
            elif a == "--labels":
                style.labels = one_of(a, v, "none, birth, signature")
            elif a == "--size":
                style.size = one_of(a, v, "auto, named, small")
            elif a == "--scale":
                style.scale = atof(v)
                if style.scale < 0.5 or style.scale > 10:
                    raise Error("--scale takes a number from 0.5 to 10")
            elif a == "--names":
                style.names = one_of(a, v, "auto, on, off")
            elif a == "--next":
                style.next_root = v
            elif a == "--from":
                style.first = Int(v)
            elif a == "--store":
                store = v
            elif a == "--out":
                out = v
            else:
                raise Error("unknown option " + a)
        i += 1
    if len(roots) == 0:
        raise Error("name the root of each step, for example: 0 00 011 0110")

    var h = history(roots, store)
    var picture = draw_history(h, roots, style)
    if out == "":
        var name = String("")
        for r in roots:
            name += ("-" if name != "" else "") + r
        if style.order != "colex":
            name += "_" + style.order
        if style.colour != "copy":
            name += "_" + style.colour
        if style.labels != "none":
            name += "_" + style.labels + "-labels"
        if not style.dead:
            name += "_no-dead"
        if style.size != "auto":
            name += "_" + style.size
        if style.scale != 1.0:
            name += "_x" + String(style.scale)
        if style.words:
            name += "_words"
        if style.first > 1:
            name += "_from" + String(style.first)
        var folder = String("figures/history/" if kind == ".svg" else "build/history/")
        out = folder + name + kind
    if out.endswith(".tex"):
        write_source(picture.scene, out, picture.width, picture.height)
    elif out.endswith(".svg"):
        save(picture.scene, out, picture.width, picture.height)
    elif out.endswith(".png"):
        # Rendered through an SVG under build/, so no SVG is left in figures/.
        var draft = "build/png/" + String(out[byte = 0 : out.byte_length() - 4]).replace("/", "_") + ".svg"
        save(picture.scene, draft, picture.width, picture.height)
        _ = run("mkdir -p \"$(dirname '" + out + "')\"")
        render_png(draft, out)
        if opaque_corners(out) > 0:
            raise Error(out + " has an opaque background")
        print("wrote", out, "(transparent)")
    else:
        raise Error("--out takes a name ending in .tex, .png or .svg")
