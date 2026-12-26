"""Where do gaps come from? Counts, in every G_k up to k = 6, the edges that lie
on a cycle but on no square.

Such an edge u-v is a gap: the graph is two-coloured, so from the root u the
vertex v is reached in 1 step and in L - 1 >= 5 steps, L the shortest cycle
through the edge, but never in 3.

Run from research/: mojo run -I mojo mojo/check_gaps.mojo
"""

from std.testing import assert_equal

from unfolding.graph import Graph, unfold
from unfolding.symmetry import isomorphic, vertex_orbits


def detour(g: Graph, u: Int, v: Int) -> Int:
    """The length of a shortest path u -> v that avoids the edge u - v, or -1."""
    var dist = List[Int](length=g.size(), fill=-1)
    dist[u] = 0
    var queue: List[Int] = [u]
    var head = 0
    while head < len(queue):
        var x = queue[head]
        head += 1
        for w in g.adj[x]:
            if (x == u and w == v) or dist[w] >= 0:
                continue
            dist[w] = dist[x] + 1
            if w == v:
                return dist[w]
            queue.append(w)
    return -1


def longest_square_free_cycle(g: Graph) -> Int:
    """Over edges on a cycle but on no square, the largest shortest-cycle length.
    0 if there is no such edge."""
    var worst = 0
    for u in range(g.size()):
        for v in g.adj[u]:
            if u < v:
                var d = detour(g, u, v)
                if d >= 5:
                    worst = max(worst, d + 1)
    return worst


def check_history(name: String, letters: List[Int], edges: Int) raises:
    """G6 of an anchored history: the next root is the node (old root, letter)."""
    var g = Graph(1)
    var r = 0
    for k in range(5):
        var u = unfold(g, r)
        for i in range(u.graph.size()):
            if u.vertex[i] == r and u.depth[i] == letters[k]:
                r = i
                break
        g = u.graph.copy()
    var found = 0
    for u in range(g.size()):
        for v in g.adj[u]:
            if u < v and detour(g, u, v) >= 5:
                found += 1
    print(name, "G6:", found, "gap edges")
    assert_equal(found, edges)


def main() raises:
    var graphs: List[Int] = [1, 1, 4, 39, 1412]
    var with_gap: List[Int] = [0, 0, 0, 0, 595]
    var level = List[Graph]()
    level.append(Graph(1))
    for k in range(5):
        var next_level = List[Graph]()
        # Only graphs with the same sizes and degrees can be isomorphic.
        var buckets = Dict[String, List[Int]]()
        for g in level:
            for r in vertex_orbits(g):
                var h = unfold(g, r).graph.copy()
                var degrees = List[Int]()
                for v in range(h.size()):
                    degrees.append(len(h.adj[v]))
                sort(degrees)
                var key = String(h.size())
                for d in degrees:
                    key += "," + String(d)
                if key not in buckets:
                    buckets[key] = List[Int]()
                var new = True
                for i in buckets[key]:
                    if isomorphic(next_level[i], h):
                        new = False
                        break
                if new:
                    buckets[key].append(len(next_level))
                    next_level.append(h^)
        level = next_level^

        var bad = 0
        var six = 0
        var eight = 0
        for g in level:
            var worst = longest_square_free_cycle(g)
            bad += 1 if worst > 0 else 0
            six += 1 if worst == 6 else 0
            eight += 1 if worst == 8 else 0
        print(
            "G" + String(k + 2) + ":",
            len(level),
            "graphs,",
            bad,
            "with a gap edge (longest cycle 6:",
            six,
            ", 8:",
            eight,
            ")",
        )
        assert_equal(len(level), graphs[k])
        assert_equal(bad, with_gap[k])
    check_history("0^w   ", [0, 0, 0, 0, 0], 2)
    check_history("01^w  ", [1, 1, 1, 1, 1], 0)
    check_history("(01)^w", [1, 0, 1, 0, 1], 2)
    print("all checks passed")
