"""The stay leaves of G7 of 0^w bound its longest path, and so the growth constant.

Every length d in D(u) gives G_(k+1) the leaf (u, d + 1) (docs/paths/window.md, Lifting). A path
uses at most two leaves, so it has at most |G_(k+1)| - leaves + 2 nodes. The stored table
gives D(u) on G6, so a lower bound on the leaves of G7; |G7| <= 566198 comes from its
certificates (docs/paths/path-lengths.md). Then |G8| <= |G7| (l + 1) + 1 with l the longest path of
G7 in edges, and c <= log2(|G8| + 1) / 2^8 (docs/growth/growth-constant.md).

Run from research/: mojo run -I mojo mojo/check_leaf_bound.mojo
"""

from std.math import log2
from std.testing import assert_true

from unfolding.graph import unfold
from unfolding.histories import stationary


def main() raises:
    var words = List[String]()
    var res = stationary(6, words)
    ref g = res[0]
    var table = Dict[String, Int]()
    with open("lengths/g6-stationary.txt", "r") as f:
        for line in f.read().split("\n"):
            if line and not line.startswith("#"):
                var parts = line.split(" ")
                table[String(parts[0])] = atol(parts[1])
    var dist = List[Int](length=g.size(), fill=-1)
    dist[res[1]] = 0
    var queue: List[Int] = [res[1]]
    var head = 0
    while head < len(queue):
        var x = queue[head]
        head += 1
        for w in g.adj[x]:
            if dist[w] < 0:
                dist[w] = dist[x] + 1
                queue.append(w)
    var leaves = 0
    for v in range(g.size()):
        # D(v) holds dist(v), dist(v) + 2, ..., the stored lower bound.
        leaves += (table[words[v]] - dist[v]) // 2 + 1
    var nodes = 566198
    var longest = nodes - leaves + 1
    var c = log2(Float64(nodes) * Float64(longest + 1) + 2.0) / 256.0
    print("leaves of G7 >=", leaves, "| longest path of G7 (edges) <=", longest, "| c <=", c)
    assert_true(c < 0.1455)
