"""What a jump hands to the new graph's clock (docs/rule/causal.md, "What a
graph remembers of its jump").

A walk that jumps from the node u starts U(G, u) at some reading s, and the node
(v, d) there reads s + d. The handover says how s depends on u. It changes no
walk, only which nodes of different histories have the same label.
"""

from unfolding.graph import Graph, unfold

comptime RESET = 0
"""s = 0: nothing is remembered."""
comptime KEPT = 1
"""s = reading(u) + cost: the total unfolding's labels, at cost 1."""
comptime DEPTH = 2
"""s = depth(u) + 1: only how deep in its graph the walk jumped."""
comptime PAST = 3
"""s is u's whole label: every history stays apart."""


@fieldwise_init
struct Handover(TrivialRegisterPassable):
    var kind: Int
    var parameter: Int
    """The cost of a KEPT jump."""


@fieldwise_init
struct Stage(Copyable, Movable):
    """The last graph of one history."""

    var graph: Graph
    var labels: List[String]
    var reading: List[Int]
    """Each node's last entry, a number."""
    var depth: List[Int]


def first() -> Stage:
    """G1, one vertex, its label empty."""
    return Stage(Graph(1), [""], [0], [0])


struct Causes(Movable):
    """How often a walked edge reads as late as the step that needs it."""

    var steps: Int
    """Steps along an edge, in every history."""
    var level: Int
    """Those whose edge reads the same as the step."""
    var later: Int
    """Those whose edge reads later than the step."""

    def __init__(out self):
        self.steps = 0
        self.level = 0
        self.later = 0


def jump(rule: Handover, g: Stage, u: Int, mut causes: Causes) -> Stage:
    """U(G, u), labelled, with its steps counted into `causes`."""
    var h = unfold(g.graph, u)
    var start = 0
    var stem = String("")
    if rule.kind == KEPT:
        start = g.reading[u] + rule.parameter
    elif rule.kind == DEPTH:
        start = g.depth[u] + 1
    elif rule.kind == PAST:
        stem = "<" + g.labels[u] + ">+"

    var labels = List[String]()
    var reading = List[Int]()
    for i in range(h.graph.size()):
        var prefix = g.labels[h.vertex[i]]
        reading.append(start + h.depth[i])
        var entry = stem + String(start + h.depth[i])
        labels.append(entry if prefix == "" else prefix + ", " + entry)

    for a in range(h.graph.size()):
        for b in h.graph.adj[a]:
            var x = h.vertex[a]
            var y = h.vertex[b]
            if h.depth[b] != h.depth[a] + 1 or x == y:
                continue  # each step once; a stay walks no edge
            # An edge was made by the step to its deeper end.
            var made = x if g.depth[x] > g.depth[y] else y
            causes.steps += 1
            causes.level += Int(g.reading[made] == reading[b])
            causes.later += Int(g.reading[made] > reading[b])

    var graph = h.graph.copy()
    var depth = h.depth.copy()
    return Stage(graph^, labels^, reading^, depth^)


def merged_sizes(rule: Handover, graphs: Int, mut causes: Causes) raises -> List[Int]:
    """The distinct labels of every history's G1, G2, ... G(graphs)."""
    var level: List[Stage] = [first()]
    var sizes: List[Int] = [1]
    for _ in range(graphs - 1):
        var next = List[Stage]()
        var labels = Dict[String, Bool]()
        for g in level:
            for u in range(g.graph.size()):
                var h = jump(rule, g, u, causes)
                for label in h.labels:
                    labels[label] = True
                next.append(h^)
        sizes.append(len(labels))
        level = next^
    return sizes^
