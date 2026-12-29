"""Sizes of the histories under variants of the unfolding rule.

Each variant changes one choice in U(G, r); see ../docs/other-rules/variants.md.
The next root is always the origin. Self-contained; run with
`mojo run experiments/variants.mojo` from `research/`. Tested with Mojo 1.3.0.
"""


@fieldwise_init
struct Rule(Copyable, Movable):
    var name: String
    var directed: Bool  # keep the arrows: walks only go deeper
    var rootless: Bool  # walks may start at every vertex
    var stays: Bool  # a step may stay put
    var visits: Int  # visits allowed to one vertex before a walk stops
    var lingers: Bool  # a stay may be a middle step of a walk, when visits > 1


def walk(
    adj: List[List[Int]],
    v: Int,
    d: Int,
    visits: Int,
    lingers: Bool,
    mut used: List[Int],
    mut seen: List[List[Bool]],
):
    """Record every length at which a walk at v can still continue."""
    while len(seen[v]) <= d:
        seen[v].append(False)
    seen[v][d] = True
    for w in adj[v]:
        if used[w] < visits:
            used[w] += 1
            walk(adj, w, d + 1, visits, lingers, used, seen)
            used[w] -= 1
    if lingers and used[v] < visits:
        used[v] += 1
        walk(adj, v, d + 1, visits, lingers, used, seen)
        used[v] -= 1


def unfold(adj: List[List[Int]], rule: Rule) -> List[List[Int]]:
    """U(G, 0). Node 0 of the result is the origin (0, 0)."""
    var n = len(adj)
    var seen = List[List[Bool]]()
    for _ in range(n):
        seen.append(List[Bool]())
    var used = List[Int](length=n, fill=0)
    for s in range(n if rule.rootless else 1):
        used[s] = 1
        walk(adj, s, 0, rule.visits, rule.lingers, used, seen)
        used[s] = 0

    var width = 1
    for v in range(n):
        width = max(width, len(seen[v]) + 1)

    var index = List[Int](length=n * width, fill=-1)
    var out = List[List[Int]]()

    def node(v: Int, d: Int) {mut index, mut out, imm n} -> Int:
        var key = d * n + v
        if index[key] < 0:
            index[key] = len(out)
            out.append(List[Int]())
        return index[key]

    _ = node(0, 0)
    for u in range(n):
        for d in range(len(seen[u])):
            if not seen[u][d]:
                continue
            var a = node(u, d)
            var ends = adj[u].copy()
            if rule.stays:
                ends.append(u)
            for w in ends:
                var b = node(w, d + 1)
                out[a].append(b)
                if not rule.directed:
                    out[b].append(a)
    return out^


def edge_count(adj: List[List[Int]], directed: Bool) -> Int:
    var total = 0
    for row in adj:
        total += len(row)
    return total if directed else total // 2


def run(rule: Rule, start: List[List[Int]], steps: Int):
    var g = start.copy()
    var nodes = String(len(g))
    var edges = String(edge_count(g, rule.directed))
    for _ in range(steps):
        g = unfold(g, rule)
        nodes += " " + String(len(g))
        edges += " " + String(edge_count(g, rule.directed))
    print(rule.name)
    print("  nodes", nodes)
    print("  edges", edges)


def main():
    var point: List[List[Int]] = [List[Int]()]
    var edge: List[List[Int]] = [[1], [0]]
    run(Rule("rooted, undirected (the current rule)", False, False, True, 1, False), point, 5)
    run(Rule("rooted, directed", True, False, True, 1, False), point, 9)
    run(Rule("rootless, directed", True, True, True, 1, False), point, 8)
    run(Rule("rootless, undirected", False, True, True, 1, False), point, 3)
    run(Rule("no stays, from a point", False, False, False, 1, False), point, 5)
    run(Rule("no stays, from an edge", False, False, False, 1, False), edge, 5)
    run(Rule("second visit allowed", False, False, True, 2, True), point, 2)
    run(Rule("second visit, a stay only ends a walk", False, False, True, 2, False), point, 3)
