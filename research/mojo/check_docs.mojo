"""Checks that the notes stay navigable.

Run from research/: `mojo run mojo/check_docs.mojo`.

Every relative link in the Markdown files must point at something that exists,
every note in docs/ (in any theme folder) must be linked from CLAUDE.md, every program in mojo/
must be named in mojo/README.md, and every file of the Lean core in its README.
"""

from std.os import listdir
from std.os.path import exists, isdir


def read(path: String) raises -> String:
    with open(path, "r") as f:
        return f.read()


def docs_roots() -> List[String]:
    return ["docs", "mojo", "lean", "Unfolding", "archive"]


def markdown_files(folder: String, mut found: List[String]) raises:
    for name in listdir(folder):
        var n = String(name)
        var path = folder + "/" + n
        if n.endswith(".md"):
            found.append(path)
        elif isdir(path) and (folder.startswith("./docs") or n in docs_roots()):
            markdown_files(path, found)


def broken_links(path: String) raises -> Int:
    var folder = String(path[byte = : path.rfind("/")])
    var text = read(path)
    var bad = 0
    var opener: List[String] = ["](", 'src="']
    var closer: List[String] = [")", '"']
    for k in range(len(opener)):
        var parts = text.split(opener[k])
        for i in range(1, len(parts)):
            var target = String(parts[i].split(closer[k])[0])
            var file = String(target.split("#")[0])
            target = file
            if target == "" or target.startswith("http") or target.startswith("mailto:"):
                continue
            if not exists(folder + "/" + target):
                print(path + ": broken link to " + target)
                bad += 1
    return bad


def unlisted(folder: String, suffix: String, index: String) raises -> Int:
    var text = read(index)
    var bad = 0
    for name in listdir(folder):
        var n = String(name)
        if n.endswith(suffix) and n not in text:
            print(index + " does not mention " + folder + "/" + n)
            bad += 1
    return bad


def unlisted_notes(folder: String, index: String) raises -> Int:
    """Every note under `folder`, at any depth, is named in `index`."""
    var bad = unlisted(folder, ".md", index)
    for name in listdir(folder):
        var path = folder + "/" + String(name)
        if isdir(path):
            bad += unlisted_notes(path, index)
    return bad


def main() raises:
    var files: List[String] = ["../CLAUDE.md", "../README.md"]
    markdown_files(".", files)
    var bad = 0
    for path in files:
        bad += broken_links(path)
    bad += unlisted_notes("docs", "../CLAUDE.md")
    bad += unlisted("mojo", ".mojo", "mojo/README.md")
    bad += unlisted("lean/Unfolding", ".lean", "lean/Unfolding/README.md")
    if bad > 0:
        raise Error(String(bad) + " problems")
    print("notes ok: " + String(len(files)) + " Markdown files")
