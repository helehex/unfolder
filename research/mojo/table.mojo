"""Assemble lengths/g6-stationary.txt: a lower and an upper bound on the longest
path from the root to every node of G6 (history 0^w).

Lower bounds come from the saved paths, each checked here against the unfolding.
Upper bounds come from the saved certificates, one global and the rest per node,
all checked here. Outside the main block both are carried along the only way in:
D(v) = D(c) + D_B(c, v).

    mojo run -I mojo mojo/table.mojo PATHS PROOFS [FOUND]      (from research/)

PATHS is witnesses/g6-stationary-ends.paths.gz and PROOFS is
lengths/upper-nodes.txt.gz, both unpacked. FOUND is the output of
search_g6.mojo. With it, also check that every length from dist(v) to the lower
bound was found, so that D(v) has no hole below it
(`mojo run tasks.mojo lengths` does all the steps).
"""

from std.sys import argv
from std.testing import assert_equal, assert_true

from unfolding.certificate import T, Checker, load_certificate, load_proofs, read
from unfolding.graph import Graph
from unfolding.histories import stationary
from unfolding.lengths import blocks


def lines(path: String) raises -> List[List[String]]:
    """The fields of every line that is not empty or a comment."""
    var out = List[List[String]]()
    for line in read(path).split("\n"):
        var parts = List[String]()
        for p in line.split(" "):
            if p:
                parts.append(String(p))
        if parts and not parts[0].startswith("#"):
            out.append(parts^)
    return out^


def _paths_to(g: Graph, v: Int, goal: Int, d: Int, mut used: List[Bool], mut best: Int):
    if v == goal:
        best = max(best, d)
        return
    for w in g.adj[v]:
        if not used[w]:
            used[w] = True
            _paths_to(g, w, goal, d + 1, used, best)
            used[w] = False


def main() raises:
    var args = argv()
    var words = List[String]()
    var built = stationary(6, words)
    ref g = built[0]
    var r = built[1]
    var n = g.size()
    var ids = Dict[String, Int]()
    for i in range(n):
        ids[words[i]] = i

    var dist = List[Int](length=n, fill=-1)
    dist[r] = 0
    var queue: List[Int] = [r]
    var head = 0
    while head < len(queue):
        var u = queue[head]
        head += 1
        for w in g.adj[u]:
            if dist[w] < 0:
                dist[w] = dist[u] + 1
                queue.append(w)

    var in_block = List[Bool](length=n, fill=False)
    var block_edges = List[Tuple[Int, Int]]()
    for b in blocks(g, r):
        if len(b.edges) > len(block_edges):
            block_edges = b.edges.copy()
    for e in block_edges:
        in_block[e[0]] = True
        in_block[e[1]] = True

    var lower = List[Int](length=n, fill=-1)
    lower[r] = 0
    var used = List[Bool](length=n, fill=False)
    for parts in lines(String(args[1])):
        var path = List[Int]()
        for p in parts:
            path.append(atol(p))
        assert_equal(path[0], r)
        for i in range(len(path)):
            assert_true(not used[path[i]], "repeats a node")
            used[path[i]] = True
            if i:
                assert_true(g.has_edge(path[i - 1], path[i]), "not an edge")
        for v in path:
            used[v] = False
        var end = path[len(path) - 1]
        lower[end] = max(lower[end], len(path) - 1)

    var proof = load_certificate("lengths/upper-global.txt", ids)
    # The certificate's edges are exactly the edges of the main block.
    var wanted = Dict[Int, Bool]()
    for e in block_edges:
        wanted[min(e[0], e[1]) * n + max(e[0], e[1])] = True
    assert_equal(len(proof.edges), len(block_edges))
    for e in proof.edges:
        assert_true(min(e[0], e[1]) * n + max(e[0], e[1]) in wanted)
    assert_equal(proof.root, r)
    var checker = Checker(n, proof.edges, r)
    var everywhere = checker.check(T, proof.K, proof.rows, Dict[Int, Int]())
    assert_equal(everywhere, proof.bound)

    var single = List[Int](length=n, fill=-1)
    for proof_of in load_proofs(String(args[2]), ids):
        for v in proof_of.targets:
            var fixed = Dict[Int, Int]()
            var u = checker.check_tree(v, proof.K, proof_of.cases, proof_of.top, fixed)
            if single[v] < 0 or u < single[v]:
                single[v] = u
    var upper = List[Int](length=n, fill=-1)
    for v in range(n):
        if in_block[v]:
            var u = everywhere if single[v] < 0 else min(everywhere, single[v])
            # Lengths at v have the parity of dist(r, v).
            upper[v] = u - (u - dist[v]) % 2
    upper[r] = 0

    # Everything hanging off the main block, by exact enumeration from where it hangs.
    var outside = Graph(n)
    var block_set = Dict[Int, Bool]()
    for e in block_edges:
        block_set[min(e[0], e[1]) * n + max(e[0], e[1])] = True
    for u in range(n):
        for w in g.adj[u]:
            if u < w and u * n + w not in block_set:
                outside.add_edge(u, w)
    for c in range(n):
        if not in_block[c]:
            continue
        var hanging: List[Int] = [c]
        var seen = List[Bool](length=n, fill=False)
        seen[c] = True
        var at = 0
        while at < len(hanging):
            for w in outside.adj[hanging[at]]:
                if not seen[w]:
                    seen[w] = True
                    hanging.append(w)
                    assert_true(not in_block[w], "hangs from two nodes")
            at += 1
        for i in range(1, len(hanging)):
            var v = hanging[i]
            var best = -1
            used[c] = True
            _paths_to(outside, c, v, 0, used, best)
            used[c] = False
            lower[v] = max(lower[v], lower[c] + best)
            upper[v] = upper[c] + best

    var top_lower = 0
    var top_upper = 0
    for v in range(n):
        assert_true(lower[v] >= 0 and upper[v] >= 0, "a node without bounds")
        assert_true(lower[v] <= upper[v] and (upper[v] - lower[v]) % 2 == 0, words[v])
        top_lower = max(top_lower, lower[v])
        top_upper = max(top_upper, upper[v])

    var out = String(
        "# G6 of 0^w: node (depth word), then lower and upper bound on the longest path from the root.\n"
        "# D(v) holds dist(v), dist(v)+2, ..., lower; nothing above upper.\n"
    )
    for v in range(n):
        out += words[v] + " " + String(lower[v]) + " " + String(upper[v]) + "\n"
    with open("lengths/g6-stationary.txt", "w") as f:
        f.write(out)

    if len(args) > 3:
        var found = List[List[Bool]](length=n, fill=List[Bool](length=n, fill=False))
        for parts in lines(String(args[3])):
            var v = ids[parts[0]]
            for i in range(1, len(parts)):
                found[v][atol(parts[i])] = True
        var missing = 0
        for v in range(n):
            for d in range(dist[v], lower[v] + 1, 2):
                missing += 0 if found[v][d] else 1
        assert_equal(missing, 0, "lengths below the lower bounds were not found")
        print("every length up to the lower bounds is witnessed")

    print("longest path: at least", top_lower, "at most", top_upper)
    var exact = 0
    var gap_free = True
    var open = String("")
    for v in range(n):
        if lower[v] == upper[v]:
            exact += 1
        else:
            open += " " + words[v] + ": (" + String(lower[v]) + ", " + String(upper[v]) + ")"
            gap_free = gap_free and upper[v] - lower[v] <= 2
    print("exact at", exact, "of", n, "nodes; open:" + open)
    print("gap-free: proved" if gap_free else "gap-free: not decided")
    print("distance below the maximum (at least, at most): nodes")
    var spread = List[Int](length=(top_lower + 1) * (top_lower + 1), fill=0)
    for v in range(n):
        spread[max(top_lower - upper[v], 0) * (top_lower + 1) + top_lower - lower[v]] += 1
    for i in range(len(spread)):
        if spread[i]:
            print("  ", i // (top_lower + 1), i % (top_lower + 1), spread[i])
