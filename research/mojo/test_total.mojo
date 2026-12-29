"""The total unfolding (docs/rule/total-unfolding.md) and the labels of histories.

A history's labels are its depth words shifted by one vector (docs/rule/notation.md):
a node over v at depth d is labelled [label of v, start + d], the start being one
tick after the root. Merged over every history they are the total unfolding.

Run: mojo run -I mojo mojo/test_total.mojo
"""

from unfolding.graph import Graph, unfold
from unfolding.total import Level, total_unfolding, birth_node, list_text, time


def check(ok: Bool, what: String) raises:
    if not ok:
        raise Error("failed: " + what)


def visit(
    g: Graph, labels: List[List[Int]], k: Int, levels: List[Level],
    mut nodes: List[Dict[String, Bool]], mut arrows: List[Dict[String, Bool]],
) raises -> Int:
    """Collects the labels of G(k+1) and all that follow. Returns how many graphs."""
    for v in range(g.size()):
        nodes[k][list_text(labels[v])] = True
        for w in g.adj[v]:
            if time(labels[v]) + 1 == time(labels[w]):
                arrows[k][list_text(labels[v]) + list_text(labels[w])] = True
            else:
                check(time(labels[w]) + 1 == time(labels[v]), "an edge takes one tick")
    var count = 1
    if k + 1 < len(levels):
        for root in range(g.size()):
            var up = unfold(g, root)
            var next = List[List[Int]]()
            for x in range(len(up.depth)):
                var word = labels[up.vertex[x]].copy()
                word.append(time(labels[root]) + 1 + up.depth[x])
                next.append(word^)
            count += visit(up.graph, next, k + 1, levels, nodes, arrows)
    return count


def main() raises:
    var levels = total_unfolding(4)
    var nodes = List[Dict[String, Bool]]()
    var arrows = List[Dict[String, Bool]]()
    for _ in range(len(levels)):
        nodes.append(Dict[String, Bool]())
        arrows.append(Dict[String, Bool]())
    var root: List[List[Int]] = [List[Int]()]
    var graphs = visit(Graph(1), root, 0, levels, nodes, arrows)

    var sizes: List[Int] = [1, 2, 7, 39]
    for k in range(len(levels)):
        check(levels[k].size() == sizes[k] and len(nodes[k]) == sizes[k], "1, 2, 7, 39 labels")
        for word in levels[k].words:
            check(list_text(word) in nodes[k], "the same labels")
        check(len(levels[k].tail) == len(arrows[k]), "as many arrows")
        for e in range(len(levels[k].tail)):
            var a = list_text(levels[k].words[levels[k].tail[e]])
            var b = list_text(levels[k].words[levels[k].head[e]])
            check(a + b in arrows[k], "the same arrows")
    for k in range(len(levels)):
        ref level = levels[k]
        for e in range(len(level.tail)):
            var born = birth_node(level.words[level.tail[e]], level.words[level.head[e]])
            check(len(born) < k and list_text(born) in nodes[len(born)], "born of a node of an earlier graph")
        for e in range(len(level.from_) if k + 1 < len(levels) else 0):
            var u = level.words[level.from_[e]].copy()
            var born = birth_node(u, levels[k + 1].words[level.to[e]])
            check(list_text(born) == list_text(u), "a jump is born of the node it leaves")
    print("total unfolding: matches the", graphs, "histories' graphs")
