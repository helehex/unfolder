"""The higher-order rule on granular walks (docs/walks/higher-order.md, section 3).

    mojo run -I mojo -I experiments experiments/granular.mojo

H(G, r): step from r up to its copy in U(G, r), walk a path there, and step down
to the vertex under its end. A node of H is (name)n: a name from either level,
reached after n steps. H is the union of all these walks.
"""

from unfolding.repeats import unfold, Adj


struct Union(Movable):
    var adj: Adj
    var name: List[Int]
    """Nodes of U(G) are named 0.., and the vertex v of G is named -1 - v."""
    var step: List[Int]
    var id: Dict[Int, Int]

    def __init__(out self):
        self.adj = Adj()
        self.name = List[Int]()
        self.step = List[Int]()
        self.id = Dict[Int, Int]()

    def node(mut self, name: Int, step: Int) raises -> Int:
        var key = name * 1_000_000 + step
        if key not in self.id:
            self.id[key] = len(self.adj)
            self.adj.append(List[Int]())
            self.name.append(name)
            self.step.append(step)
        return self.id[key]

    def edge(mut self, a: Int, b: Int):
        if b not in self.adj[a]:
            self.adj[a].append(b)
            self.adj[b].append(a)


def walk(
    mut h: Union, up: Adj, under: List[Int], x: Int, n: Int, mut used: List[Bool],
    mut steps: Int,
) raises:
    """The walk stands on node x of U(G), after n steps."""
    steps += 1
    if steps > 50_000_000:
        raise Error("too many walks")
    used[x] = True
    var here = h.node(x, n)
    h.edge(h.node(-1 - under[x], n + 1), here)  # step down
    for y in up[x]:
        if not used[y]:
            h.edge(here, h.node(y, n + 1))
            walk(h, up, under, y, n + 1, used, steps)
    used[x] = False


def higher(g: Adj) raises -> Union:
    var up = unfold(g, 0, 1)
    var h = Union()
    var root = h.node(-1, 0)
    var used = List[Bool](length=len(up.graph), fill=False)
    var steps = 0
    h.edge(root, h.node(0, 1))  # step up
    walk(h, up.graph, up.vertex, 0, 1, used, steps)
    return h^


def main() raises:
    var g: Adj = [List[Int]()]
    for k in range(2, 4):
        var h = higher(g)
        var edges = 0
        for row in h.adj:
            edges += len(row)
        var below = 0
        for x in h.name:
            if x < 0:
                below += 1
        print("step", k, ":", len(h.adj), "nodes,", edges // 2, "edges,", below, "named from below", flush=True)
        g = h.adj.copy()
