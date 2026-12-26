"""Fails if any figure of the notes has an opaque background.

Run from research/: `mojo run -I mojo mojo/check_figures.mojo [folder]`
(or `make check-figures`). Every SVG and PNG under the folder (default figures)
is looked at.
"""

from std.os import listdir
from std.os.path import isdir
from std.sys import argv

from figures.png import opaque_corners


def images(folder: String, mut found: List[String]) raises:
    for name in listdir(folder):
        var path = folder + "/" + String(name)
        if isdir(path):
            images(path, found)
        elif path.endswith(".svg") or path.endswith(".png"):
            found.append(path)


def main() raises:
    var folder = String(argv()[1]) if len(argv()) > 1 else String("figures")
    var files = List[String]()
    images(folder, files)
    var bad = 0
    for path in files:
        if opaque_corners(path) > 0:
            print("opaque background: " + path)
            bad += 1
    if bad > 0:
        raise Error(String(bad) + " opaque figures")
    print("figures ok: " + String(len(files)) + " transparent in " + folder)
