"""Lists of times are depth words shifted by one vector for each graph, and the
graphs of all histories, merged by them, are the total unfolding
(docs/notation.md).

Run: mojo run -I mojo mojo/test_times.mojo
"""

from figures.history import Step, next_step
from figures.levels import Level, jump_union, list_text


def check(ok: Bool, what: String) raises:
    if not ok:
        raise Error("failed: " + what)


def visit(g: Step, k: Int, levels: List[Level], mut nodes: List[Dict[String, Bool]], mut edges: List[Dict[String, Bool]]) raises -> Int:
    """Checks G(k+1) of one history and all that follow. Returns how many."""
    # One vector: each entry is the depth plus a number fixed by the graph.
    for v in range(g.size()):
        for i in range(len(g.times[v])):
            var shift = g.times[v][i] - g.words[v][i + 1]
            check(shift == g.times[0][i] - g.words[0][i + 1], "one shift for each entry")
        nodes[k][list_text(g.times[v])] = True
    for e in range(len(g.tail)):
        var a = g.tail[e]
        var b = g.head[e]
        if g.time(a) > g.time(b):
            swap(a, b)
        check(g.time(b) == g.time(a) + 1, "an edge takes one tick")
        edges[k][list_text(g.times[a]) + list_text(g.times[b])] = True
    var count = 1
    if k + 1 < len(levels):
        for root in range(g.size()):
            count += visit(next_step(g, root), k + 1, levels, nodes, edges)
    return count


def main() raises:
    var levels = jump_union(4)
    var nodes = List[Dict[String, Bool]]()
    var edges = List[Dict[String, Bool]]()
    for _ in range(len(levels)):
        nodes.append(Dict[String, Bool]())
        edges.append(Dict[String, Bool]())
    var graphs = visit(Step(), 0, levels, nodes, edges)

    var sizes: List[Int] = [1, 2, 7, 39]
    for k in range(len(levels)):
        check(levels[k].size() == sizes[k] and len(nodes[k]) == sizes[k], "1, 2, 7, 39 nodes")
        for word in levels[k].words:
            check(list_text(word) in nodes[k], "the same labels")
        check(len(levels[k].tail) == len(edges[k]), "as many arrows")
        for e in range(len(levels[k].tail)):
            var a = list_text(levels[k].words[levels[k].tail[e]])
            var b = list_text(levels[k].words[levels[k].head[e]])
            check(a + b in edges[k], "the same arrows")
    print("times:", graphs, "histories' graphs match the total unfolding")
