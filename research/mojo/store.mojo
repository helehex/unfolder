"""Looks up, computes and counts stored histories.

Run from research/, naming the root of each step:

    mojo run -I mojo mojo/store.mojo 0 00 011 0110

That prints the size of every graph of the history, reading D from
`store/` and searching only for what is missing. The last graph is counted
from D, not built, so it may be far larger than anything that fits in memory.

    --store DIR      where the records are (default store)
    --rule NAME      ur (default, ends on a repeated vertex), trail, edge-birth or both
    --budget N       path extensions per search (default 50 million)
    --most-nodes N   never build a graph larger than this (default 200000)
"""

from std.sys import argv

from unfolding.graph import Graph
from unfolding.repeats import Rule, Runs, Trail, EdgeBirth, Both
from unfolding.store import (
    DEFAULT_BUDGET,
    MOST_NODES,
    find_word,
    history_graph,
    history_graph_under,
    lengths_for,
    next_size,
    parse_word,
)


def sizes[R: Rule](store: String, roots: List[String], rule: R, most: Int) raises:
    """The size of every graph of a history under a rule other than the standard."""
    var so_far = List[String]()
    for k in range(len(roots)):
        so_far.append(roots[k])
        var here = rule.copy()
        var h = history_graph_under(store, so_far, here, most)
        var edges = 0
        for row in h.graph.adj:
            edges += len(row)
        print("G", k + 2, ": ", h.graph.size(), " nodes, ", edges // 2, " edges", sep="")


def main() raises:
    var args = argv()
    var roots = List[String]()
    var store = String("store")
    var rule = String("ur")
    var budget = DEFAULT_BUDGET
    var most = MOST_NODES
    var i = 1
    while i < len(args):
        var a = String(args[i])
        if not a.startswith("--"):
            roots.append(a)
        else:
            if i + 1 >= len(args):
                raise Error(a + " needs a value")
            var v = String(args[i + 1])
            i += 1
            if a == "--rule":
                rule = v
            elif a == "--store":
                store = v
            elif a == "--budget":
                budget = Int(v)
            elif a == "--most-nodes":
                most = Int(v)
            else:
                raise Error("unknown option " + a)
        i += 1
    if len(roots) == 0:
        raise Error("name the root of each step, for example: 0 00 011 0110")

    print("G1: 1 nodes, 0 edges")
    if rule == "trail":
        return sizes(store, roots, Trail(), most)
    if rule == "edge-birth":
        return sizes(store, roots, EdgeBirth(), most)
    if rule == "both":
        return sizes(store, roots, Both(Runs(1), EdgeBirth()), most)
    if rule != "ur":
        raise Error("unknown rule " + rule)
    var so_far = List[String]()
    for k in range(len(roots)):
        var h = history_graph(store, so_far, budget, most)
        so_far.append(roots[k])
        var root = find_word(h.words, parse_word(roots[k]))
        var lengths = lengths_for(store, so_far, h.graph, root, budget)
        var low = next_size(h.graph, lengths)
        var high = next_size(h.graph, lengths, upper=True)
        var name = "G" + String(k + 2) + ": "
        if lengths.exact():
            print(name + String(low.nodes) + " nodes, " + String(low.edges) + " edges")
        else:
            print(
                name + String(low.nodes) + " to " + String(high.nodes) + " nodes, "
                + String(low.edges) + " to " + String(high.edges) + " edges (search stopped at its budget)"
            )
