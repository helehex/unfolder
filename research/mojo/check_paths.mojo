"""Check saved witness paths against the unfolding, independently of whatever
search found them.

    mojo run -I mojo mojo/check_paths.mojo FILE...      (from research/)

A file lists one node per line as its depth word, starting at the root. The
graph is G_k of the history 0^w, where k is the number of letters in a word.
"""

from std.sys import argv
from std.testing import assert_equal, assert_true

from unfolding.histories import stationary


def main() raises:
    var args = argv()
    for a in range(1, len(args)):
        var name = String(args[a])
        var path = List[String]()
        with open(name, "r") as f:
            for line in f.read().split("\n"):
                var word = String(line.strip())
                if word and not word.startswith("#"):
                    path.append(word)
        var words = List[String]()
        var built = stationary(len(path[0].split(".")), words)
        ref g = built[0]
        var ids = Dict[String, Int]()
        for i in range(len(words)):
            ids[words[i]] = i
        assert_equal(path[0], words[built[1]], "does not start at the root")
        var used = List[Bool](length=g.size(), fill=False)
        for i in range(len(path)):
            var v = ids[path[i]]
            assert_true(not used[v], "repeats a node: " + path[i])
            used[v] = True
            if i:
                assert_true(g.has_edge(ids[path[i - 1]], v), "not an edge: " + path[i - 1] + " " + path[i])
        print(name + ": self-avoiding path of length", len(path) - 1, "ends at", path[len(path) - 1])
