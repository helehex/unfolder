"""The "Unfolder-Loop" rule: arrows kept, and each loop closed back to the node it repeats.

A fresh reimplementation of the rule described in `legacy/mojo/nova/rules.mojo`;
see ../docs/other-rules/variants.md. Runs every choice of roots up to G6 and prints the
distinct (nodes, arrows) sizes, which should be (F(2k-1), F(2k) - 1).
Run with `mojo run experiments/loop_rule.mojo` from `research/`.
"""


def walk(
    adj: List[List[Int]],
    v: Int,
    d: Int,
    mut first: List[Int],
    mut index: List[Int],
    mut out: List[List[Int]],
):
    """Extend the path ending at node (v, d) by every step, staying included."""
    var n = len(adj)
    var ends = adj[v].copy()
    ends.append(v)
    for w in ends:
        var a = index[d * n + v]
        var key = (d + 1) * n + w
        if index[key] < 0:
            index[key] = len(out)
            out.append(List[Int]())
        var b = index[key]
        if b not in out[a]:
            out[a].append(b)
        if first[w] >= 0:
            # A lasso: close it, from the repeat back to the first visit.
            var back = index[first[w] * n + w]
            if back not in out[b]:
                out[b].append(back)
        else:
            first[w] = d + 1
            walk(adj, w, d + 1, first, index, out)
            first[w] = -1


def unfold(adj: List[List[Int]], root: Int) -> List[List[Int]]:
    var n = len(adj)
    var first = List[Int](length=n, fill=-1)
    var index = List[Int](length=(n + 1) * n, fill=-1)
    var out: List[List[Int]] = [List[Int]()]
    index[root] = 0
    first[root] = 0
    walk(adj, root, 0, first, index, out)
    return out^


def arrows(adj: List[List[Int]]) -> Int:
    var total = 0
    for row in adj:
        total += len(row)
    return total


def main():
    var level: List[List[List[Int]]] = [[List[Int]()]]
    print("G1: 1 history, sizes (1, 0)")
    for k in range(2, 7):
        var next = List[List[List[Int]]]()
        var sizes = List[String]()
        for g in level:
            for r in range(len(g)):
                var h = unfold(g, r)
                var size = String("(", len(h), ", ", arrows(h), ")")
                if size not in sizes:
                    sizes.append(size)
                next.append(h^)
        level = next^
        var line = String("G", k, ": ", len(level), " histories, sizes")
        for s in sizes:
            line += " " + s
        print(line)
