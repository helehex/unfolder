"""THROWAWAY: remove once the total unfolding is settled. It is built from
nothing, on no other file, to look at the set of walks.

    mojo run mojo/test_walks_scratch.mojo [n, default 3]

The reading under test. A walk is on a graph G at a vertex x. It jumps: a tick
passes and it stands at the root of H = U(G, x). Each step then goes one row
down H, along a path of G from x (stays included). At the first repeat, the
lasso constraint, it dies on G, at a node y of H; it goes on from there by
jumping: G := H, x := y. It starts on G1, the single vertex [0]. Printed: every
walk up to where it dies in G_n. "->" is a step, "=>" a jump.
"""

from std.sys import argv


@fieldwise_init
struct Graph(Copyable, Movable):
    var label: List[List[Int]]
    var adj: List[List[Int]]


def text(label: List[Int]) -> String:
    var out = String("[")
    for k in range(len(label)):
        out += String("," if k else "", label[k])
    return out + "]"


def node(
    mut h: Graph, mut index: Dict[Int, Int], g: Graph, v: Int, d: Int, t: Int,
) raises -> Int:
    """The node (v, d) of U(G, x), made if it is not there."""
    var key = d * len(g.adj) + v
    if key not in index:
        index[key] = len(h.label)
        var label = g.label[v].copy()
        label.append(t + d)
        h.label.append(label^)
        h.adj.append(List[Int]())
    return index[key]


def explore(
    mut h: Graph, mut index: Dict[Int, Int], g: Graph, mut path: List[Int], t: Int,
) raises:
    """Adds to U(G, x) every path and lasso that goes on from `path`."""
    var end = path[len(path) - 1]
    var d = len(path) - 1
    var a = node(h, index, g, end, d, t)
    var next = g.adj[end].copy()
    next.append(end)
    for v in next:
        var b = node(h, index, g, v, d + 1, t)
        if b not in h.adj[a]:
            h.adj[a].append(b)
            h.adj[b].append(a)
        if v not in path:
            path.append(v)
            explore(h, index, g, path, t)
            _ = path.pop()


def jump(
    g: Graph, x: Int, t: Int, level: Int, last: Int, so_far: String,
    mut walks: List[String],
) raises:
    """Every walk that jumps from vertex x of g = G_level at time t."""
    var h = Graph(List[List[Int]](), List[List[Int]]())
    var index = Dict[Int, Int]()
    var path: List[Int] = [x]
    explore(h, index, g, path, t + 1)
    var root = text(h.label[index[x]])
    step(g, h, index, path, t + 1, level + 1, last, so_far + " => " + root, walks)


def step(
    g: Graph, h: Graph, index: Dict[Int, Int], mut path: List[Int], t: Int,
    level: Int, last: Int, so_far: String, mut walks: List[String],
) raises:
    """Every way on: the walk follows `path` of g, recorded in h = G_level."""
    var end = path[len(path) - 1]
    var next = g.adj[end].copy()
    next.append(end)
    for v in next:
        var y = index[len(path) * len(g.adj) + v]
        var now = t + len(path)  # the time of the node stepped to
        var on = so_far + " -> " + text(h.label[y])
        if v not in path:
            path.append(v)
            step(g, h, index, path, t, level, last, on, walks)
            _ = path.pop()
        elif level == last:
            walks.append(on)
        else:
            jump(h, y, now, level, last, on, walks)


def main() raises:
    var args = argv()
    var last = atol(args[1]) if len(args) > 1 else 3
    var seed = Graph([[0]], [List[Int]()])
    var walks = List[String]()
    jump(seed, 0, 0, 1, last, "[0]", walks)
    print(len(walks), "walks to", String("G", last))
    for walk in walks:
        print(walk)
