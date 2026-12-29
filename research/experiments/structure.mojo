"""Checks for ../docs/rule/structure.md. Run with
`mojo run -I mojo experiments/structure.mojo` from `research/`. Mojo 1.3.0.

1. Which maps does U carry along? All root-preserving maps between connected
   two-coloured graphs on up to 5 vertices, root 0.
2. The two colimits of 0^w: leaves in G2..G6.
3. Path-length sets by merging walks with equal futures.
"""

from unfolding.graph import Graph, Unfolding, unfold, path_lengths


# --- 1. maps ---------------------------------------------------------------


@fieldwise_init
struct Rooted(Movable):
    var g: Graph
    var lengths: List[List[Bool]]
    """D on g from vertex 0."""
    var u: Unfolding
    var ulengths: List[List[Bool]]
    """D on U(g, 0) from its origin, node 0."""


def two_coloured_and_connected(g: Graph) -> Bool:
    var colour = List[Int](length=g.size(), fill=-1)
    colour[0] = 0
    var queue = List[Int]()
    queue.append(0)
    var head = 0
    while head < len(queue):
        var v = queue[head]
        head += 1
        for w in g.adj[v]:
            if colour[w] < 0:
                colour[w] = 1 - colour[v]
                queue.append(w)
            elif colour[w] == colour[v]:
                return False
    return len(queue) == g.size()


def all_rooted(max_size: Int) -> List[Rooted]:
    var out = List[Rooted]()
    for n in range(1, max_size + 1):
        var pairs = List[Tuple[Int, Int]]()
        for a in range(n):
            for b in range(a + 1, n):
                pairs.append((a, b))
        for mask in range(1 << len(pairs)):
            var g = Graph(n)
            for i in range(len(pairs)):
                if (mask >> i) & 1:
                    g.add_edge(pairs[i][0], pairs[i][1])
            if not two_coloured_and_connected(g):
                continue
            var lengths = path_lengths(g, 0)
            var u = unfold(g, 0)
            var ulengths = path_lengths(u.graph, 0)
            out.append(Rooted(g^, lengths^, u^, ulengths^))
    return out^


def contains(big: List[Bool], small: List[Bool]) -> Bool:
    for d in range(len(small)):
        if small[d] and (d >= len(big) or not big[d]):
            return False
    return True


def node_of(u: Unfolding, v: Int, d: Int) -> Int:
    for i in range(len(u.vertex)):
        if u.vertex[i] == v and u.depth[i] == d:
            return i
    return -1


def maps() raises:
    var all = all_rooted(5)
    var level1 = 0
    var level2 = 0
    var not_pointwise = 0
    var folds_of_one_graph = 0
    for i in range(len(all)):
        for j in range(len(all)):
            ref x = all[i]
            ref y = all[j]
            var n = x.g.size()
            var m = y.g.size()
            var count = 1
            for _ in range(n - 1):
                count *= m
            var good = List[List[Int]]()  # embeddings x -> y
            var found = List[List[Int]]()  # non-injective maps passing level 1
            for code in range(count):
                var f = List[Int]()
                f.append(0)
                var c = code
                for _ in range(n - 1):
                    f.append(c % m)
                    c //= m
                var ok = True
                for a in range(n):
                    for b in x.g.adj[a]:
                        ok = ok and (f[a] == f[b] or y.g.has_edge(f[a], f[b]))
                if not ok:
                    continue
                var seen = List[Bool](length=m, fill=False)
                var injective = True
                var keeps_edges = True
                for a in range(n):
                    injective = injective and not seen[f[a]]
                    seen[f[a]] = True
                    for b in x.g.adj[a]:
                        keeps_edges = keeps_edges and f[a] != f[b]
                if injective and keeps_edges:
                    good.append(f^)
                    continue
                for a in range(n):
                    ok = ok and contains(y.lengths[f[a]], x.lengths[a])
                if ok:
                    found.append(f^)
            for f in found:
                level1 += 1
                var ok = True
                for k in range(len(x.u.vertex)):
                    var image = node_of(y.u, f[x.u.vertex[k]], x.u.depth[k])
                    ok = ok and image >= 0
                    if ok:
                        ok = contains(y.ulengths[image], x.ulengths[k])
                if not ok:
                    continue
                level2 += 1
                if i == j:
                    folds_of_one_graph += 1
                var pointwise = True
                for a in range(n):
                    var some = False
                    for g in good:
                        some = some or g[a] == f[a]
                    pointwise = pointwise and some
                if not pointwise:
                    not_pointwise += 1
    print("rooted graphs:", len(all))
    print("non-injective maps with D(x) inside D(fx):", level1)
    print("  of these, U f has the property too:", level2)
    print("  of those, from a graph to itself:", folds_of_one_graph)
    print("  of those, not an embedding's value at every vertex:", not_pointwise)


# --- 2. the two colimits of 0^w --------------------------------------------


def colimits():
    var g = Graph(1)
    for k in range(2, 7):
        var h = unfold(g, 0)
        # The image of iota is the copy; the image of Phi holds the stay leaf.
        var copy_leaves = 0
        var stay_leaf = 0
        for i in range(len(h.vertex)):
            var leaf = len(h.graph.adj[i]) == 1
            if h.copy[i] and leaf and k > 2:
                copy_leaves += 1
            if h.vertex[i] == 0 and h.depth[i] == 1 and leaf:
                stay_leaf += 1
        print("G", k, ": leaves in the copy", copy_leaves, ", stay leaf at origin", stay_leaf)
        g = h.graph.copy()


# --- 3. merging walks with equal futures -----------------------------------


def reach(adj: List[UInt64], v: Int, free: UInt64) -> UInt64:
    """The unvisited vertices that a walk at v can still get to."""
    var seen: UInt64 = 0
    var front: UInt64 = adj[v] & free
    while front != 0:
        seen |= front
        var next: UInt64 = 0
        for w in range(len(adj)):
            if (front >> UInt64(w)) & 1:
                next |= adj[w]
        front = next & free & ~seen
    return seen


def merged(g: Graph, name: String) raises:
    var n = g.size()
    var adj = List[UInt64]()
    for v in range(n):
        var bits: UInt64 = 0
        for w in g.adj[v]:
            bits |= UInt64(1) << UInt64(w)
        adj.append(bits)

    # A state is (end, region). Its value is the set of lengths of the walks
    # that reach it, as bits. Regions only shrink, so take the largest first.
    var states = List[Dict[UInt64, UInt64]]()
    var by_size = List[List[Tuple[Int, UInt64]]]()
    for _ in range(n):
        states.append(Dict[UInt64, UInt64]())
        by_size.append(List[Tuple[Int, UInt64]]())

    var all: UInt64 = (UInt64(1) << UInt64(n)) - 1
    var start = reach(adj, 0, all & ~UInt64(1))
    states[0][start] = 1
    var size = 0
    for w in range(n):
        size += Int((start >> UInt64(w)) & 1)
    by_size[size].append((0, start))

    var result = List[UInt64](length=n, fill=0)
    var total = 0
    var s = n - 1
    while s >= 0:
        var k = 0
        while k < len(by_size[s]):
            var v = by_size[s][k][0]
            var region = by_size[s][k][1]
            k += 1
            total += 1
            var lengths = states[v][region]
            result[v] |= lengths
            var next = adj[v] & region
            for w in range(n):
                if (next >> UInt64(w)) & 1:
                    var r = reach(adj, w, region & ~(UInt64(1) << UInt64(w)))
                    if r in states[w]:
                        states[w][r] |= lengths << 1
                    else:
                        states[w][r] = lengths << 1
                        var c = 0
                        for x in range(n):
                            c += Int((r >> UInt64(x)) & 1)
                        by_size[c].append((w, r))
        s -= 1

    var paths = path_lengths(g, 0)
    for v in range(n):
        for d in range(n):
            if paths[v][d] != Bool((result[v] >> UInt64(d)) & 1):
                raise Error("merged search disagrees with enumeration")
    print(name, ":", n, "vertices,", count_paths(g), "paths,", total, "merged states")


def _count(g: Graph, v: Int, mut used: List[Bool]) -> Int:
    var total = 1
    for w in g.adj[v]:
        if not used[w]:
            used[w] = True
            total += _count(g, w, used)
            used[w] = False
    return total


def count_paths(g: Graph) -> Int:
    var used = List[Bool](length=g.size(), fill=False)
    used[0] = True
    return _count(g, 0, used)


def main() raises:
    maps()
    colimits()
    var g = Graph(1)
    for k in range(2, 6):
        var h = unfold(g, 0)
        g = h.graph.copy()
        if k >= 4:
            merged(g, "G" + String(k))
