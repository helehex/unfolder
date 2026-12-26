"""Checks for docs/shortcut-histories.md.

1. For every graph on at most 6 vertices that is connected and two-coloured, and every
   root, the nodes (v, dist(r, v)) of U(G, r) induce a copy of G (the copy is induced).
2. For G2 .. G5 of 0^w (root = origin): the distance e(x), which is the last letter of x,
   and the longest path l(x); how far l(x) is above 2e(x) - 4, and whether D(x) has gaps.
3. (printed only) the number of root choices for G6, against the 1412 different G6.

Run from research/: mojo run -I mojo mojo/check_roots.mojo
"""

from std.testing import assert_equal

from unfolding.graph import Graph, unfold, path_lengths


def graph_from_mask(n: Int, mask: Int) -> Graph:
    var g = Graph(n)
    var bit = 0
    for a in range(n):
        for b in range(a + 1, n):
            if (mask >> bit) & 1 == 1:
                g.add_edge(a, b)
            bit += 1
    return g^


def two_coloured_connected(g: Graph, r: Int) -> Bool:
    var colour = List[Int](length=g.size(), fill=-1)
    colour[r] = 0
    var queue: List[Int] = [r]
    var head = 0
    while head < len(queue):
        var x = queue[head]
        head += 1
        for w in g.adj[x]:
            if colour[w] < 0:
                colour[w] = 1 - colour[x]
                queue.append(w)
            elif colour[w] == colour[x]:
                return False
    return len(queue) == g.size()


def check_copy() raises:
    var tested = 0
    for n in range(2, 7):
        for mask in range(1 << (n * (n - 1) // 2)):
            var g = graph_from_mask(n, mask)
            if not two_coloured_connected(g, 0):
                continue
            for r in range(n):
                var u = unfold(g, r)
                var node_of = List[Int](length=n, fill=-1)
                for i in range(len(u.vertex)):
                    if u.copy[i]:
                        node_of[u.vertex[i]] = i
                for a in range(n):
                    for b in range(a + 1, n):
                        assert_equal(g.has_edge(a, b), u.graph.has_edge(node_of[a], node_of[b]))
                tested += 1
    print("induced copy holds for", tested, "(graph, root) pairs, n <= 6")


def main() raises:
    check_copy()

    var g = Graph(1)
    for k in range(2, 6):
        var u = unfold(g, 0)
        var n = u.graph.size()
        var lengths = path_lengths(u.graph, 0)
        var gaps = 0
        var below = 0
        var worst = 100
        var best = -100
        var top = 0
        for v in range(n):
            var e = u.depth[v]
            var l = -1
            var count = 0
            for d in range(n):
                if lengths[v][d]:
                    l = d
                    count += 1
            top = max(top, l)
            if count != (l - e) // 2 + 1:
                gaps += 1
            var excess = l - (2 * e - 4)
            worst = min(worst, excess)
            best = max(best, excess)
            if excess < 0:
                below += 1
        print("G" + String(k) + ": nodes", n, "| longest path", top, "| gaps", gaps, "| l - (2e - 4) from", worst, "to", best, "| below 0:", below)
        g = u.graph.copy()
    print("root choices r1 .. r5 for G6: 1 * 2 * 5 * 12 *", g.size() // 1, "(sizes of G1 .. G5), against 1412 different G6 (earlier check)")
