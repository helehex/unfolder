"""Graphs of histories that more than one check needs."""

from .graph import Graph, unfold
from .symmetry import isomorphic, vertex_orbits


def stationary(steps: Int, mut words: List[String]) -> Tuple[Graph, Int]:
    """(G_steps, r_steps) of 0^w, filling words[i] with the depth word of node i.

    Nodes are numbered in the colexicographic order of their words.
    """
    var g = Graph(1)
    var r = 0
    words = ["0"]
    for _ in range(steps - 1):
        var u = unfold(g, r)
        var next = List[String]()
        for i in range(u.graph.size()):
            next.append(words[u.vertex[i]] + "." + String(u.depth[i]))
        for i in range(u.graph.size()):
            if u.vertex[i] == r and u.depth[i] == 0:
                r = i
                break
        words = next^
        g = u.graph.copy()
    return (g^, r)


def next_level(level: List[Graph]) raises -> List[Graph]:
    """Every U(G, r), G in `level` and r any root, once up to isomorphism."""
    var out = List[Graph]()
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
                if isomorphic(out[i], h):
                    new = False
                    break
            if new:
                buckets[key].append(len(out))
                out.append(h^)
    return out^
