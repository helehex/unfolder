"""Exact D(v) of every graph in a file, for comparison with the Python reference.

    mojo run -I mojo mojo/lengths_of.mojo FILE OUT

FILE holds (graph, root) pairs in the format of src/all_histories.py. OUT gets one
line per pair: the vertices' length sets, separated by semicolons.
"""

from std.sys import argv

from unfolding.graph import Graph
from unfolding.lengths import exact_lengths


def main() raises:
    var args = argv()
    var tokens = List[String]()
    with open(String(args[1]), "r") as f:
        for line in f.read().split("\n"):
            for item in line.split(" "):
                if item.byte_length() > 0:
                    tokens.append(String(item))
    var at = 0
    var out = String("")
    var pairs = 0
    while at < len(tokens):
        var n = atol(tokens[at + 1])
        var r = atol(tokens[at + 2])
        at += 3
        var g = Graph(n)
        for v in range(n):
            var degree = atol(tokens[at])
            at += 1
            for _ in range(degree):
                g.adj[v].append(atol(tokens[at]))
                at += 1
        var lengths = exact_lengths(g, r)
        for v in range(n):
            for d in range(n):
                if lengths.has(v, d):
                    out += String(d) + " "
            out += ";"
        out += "\n"
        pairs += 1
    with open(String(args[2]), "w") as f:
        f.write(out)
    print("pairs", pairs)
