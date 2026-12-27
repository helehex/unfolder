"""Zigzag unfoldings (docs/higher-order.md, section 3). From research/:

    mojo run -I mojo -I experiments experiments/zigzag.mojo

Z joins G (below) to U(G) (above), each node of G to the nodes over it. With one
copy of G a walk that comes back to a node closes there, as a lasso does. With
two copies (G -> U(G) <- G) the second is fresh, and both carry the names of G.
The next graph is the union of all walks on Z, merged by (name, length).
"""

from memories import unfold, Adj, Search, BUDGET


def zigzag(g: Adj, copies: Int, copy_only: Bool) raises -> Adj:
    """Nodes of G come first, then those of U(G), then the second copy of G."""
    var up = unfold(g, 0, 1)
    var n = len(g)
    var m = len(up.graph)
    var z = Adj()
    for _ in range(n + m + n * (copies - 1)):
        z.append(List[Int]())
    for v in range(n):
        for w in g[v]:
            z[v].append(w)
            if copies == 2:
                z[n + m + v].append(n + m + w)
    for i in range(m):
        for w in up.graph[i]:
            z[n + i].append(n + w)
    var first = List[Bool](length=n, fill=True)
    # nodes of U are numbered by depth, so the first over v is its copy
    for i in range(len(up.vertex)):
        var v = up.vertex[i]
        if copy_only and not first[v]:
            continue
        first[v] = False
        z[v].append(n + i)
        z[n + i].append(v)
        if copies == 2:
            z[n + m + v].append(n + i)
            z[n + i].append(n + m + v)
    return z^


def merged(z: Adj, seen: List[List[Bool]], names: Int) -> Adj:
    """Edges name(x)d - name(w)(d+1) for d in D(x), w equal or next to x.
    A node x of Z past the first `names` is the second copy of x - names."""
    var deepest = 0
    for row in seen:
        deepest = max(deepest, len(row))
    var index = List[Int](length=(deepest + 1) * names, fill=-1)
    var h = Adj()
    for x in range(len(z)):
        for d in range(len(seen[x])):
            if not seen[x][d]:
                continue
            var near = z[x].copy()
            near.append(x)
            for w in near:
                var a = d * names + (x if x < names else x - names)
                var b = (d + 1) * names + (w if w < names else w - names)
                for end in [a, b]:
                    if index[end] < 0:
                        index[end] = len(h)
                        h.append(List[Int]())
                var i = index[a]
                var j = index[b]
                if j not in h[i]:
                    h[i].append(j)
                    h[j].append(i)
    # the walk starts at name 0, time 0: put it first, as the next root
    var o = index[0]
    if o > 0:
        for i in range(len(h)):
            for k in range(len(h[i])):
                if h[i][k] == o:
                    h[i][k] = 0
                elif h[i][k] == 0:
                    h[i][k] = o
        h.swap_elements(0, o)
    return h^


def main() raises:
    for copies in [1, 2]:
        for copy_only in [True, False]:
            var g: Adj = [List[Int]()]
            var line = String("1")
            for _ in range(4):
                var z = zigzag(g, copies, copy_only)
                var search = Search(len(z), 1)
                search.visit(z, 0)
                var cut = search.steps >= BUDGET
                var names = len(z) - len(g) * (copies - 1)
                g = merged(z, search.seen, names)
                line += String(", ", "≥ " if cut else "", len(g))
                print(copies, "copies, join", "copy:" if copy_only else "all:", line, flush=True)
                if cut or len(g) > 14:
                    break
