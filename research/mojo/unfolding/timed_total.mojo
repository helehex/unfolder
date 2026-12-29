"""Every history of a clock rule (docs/other-rules/clocks.md), and their union
by label.

A node's label lists its readings, one for each unfolding. No reading depends
on the root, so equal labels in different histories are the same node.
"""

from unfolding.graph import Graph
from unfolding.timed import unfold_by, Reading


@fieldwise_init
struct History(Copyable, Movable):
    """The last graph of one history."""

    var graph: Graph
    var labels: List[String]
    var readings: List[Reading]
    """The last entry of each label."""


def label_after(prefix: String, t: Reading) -> String:
    """The label of the node that reads t over the node labelled `prefix`."""
    var entry = String(t.a) if t.b == 1 else String(t.a, "/", t.b)
    return entry if prefix == "" else prefix + ", " + entry


def start() -> History:
    """G1, one vertex, its label empty."""
    return History(Graph(1), [""], [Reading(0, 1)])


def every_root(rule: Int, level: List[History]) raises -> List[History]:
    """Each history of `level` unfolded once, about each of its nodes."""
    var out = List[History]()
    for h in level:
        for r in range(h.graph.size()):
            var u = unfold_by(rule, h.graph, r)
            var labels = List[String]()
            var readings = List[Reading]()
            for i in range(u.graph.size()):
                labels.append(label_after(h.labels[u.vertex[i]], u.clock[i]))
                readings.append(u.clock[i].copy())
            var graph = u.graph.copy()
            out.append(History(graph^, labels^, readings^))
    return out^


struct Union(Movable):
    """The graphs of many histories, merged by label. Edges are undirected."""

    var labels: List[String]
    var readings: List[Reading]
    var prefixes: List[String]
    """Each node's label without its last entry."""
    var index: Dict[String, Int]
    var tail: List[Int]
    var head: List[Int]

    def __init__(out self, level: List[History], previous: Dict[String, Int]) raises:
        """`previous` numbers the labels of the union one graph back."""
        var labels = List[String]()
        var readings = List[Reading]()
        var prefixes = List[String]()
        var index = Dict[String, Int]()
        var tail = List[Int]()
        var head = List[Int]()
        var joined = Dict[Int, Bool]()
        for h in level:
            var here = List[Int]()
            for i in range(h.graph.size()):
                if h.labels[i] not in index:
                    index[h.labels[i]] = len(labels)
                    labels.append(h.labels[i])
                    readings.append(h.readings[i].copy())
                    var cut = h.labels[i].split(", ")
                    var prefix = String("")
                    for k in range(len(cut) - 1):
                        prefix += (", " if k else "") + String(cut[k])
                    prefixes.append(prefix)
                here.append(index[h.labels[i]])
            for a in range(h.graph.size()):
                for b in h.graph.adj[a]:
                    var x = here[a]
                    var y = here[b]
                    var key = (min(x, y) << 32) + max(x, y)
                    if key not in joined:
                        joined[key] = True
                        tail.append(x)
                        head.append(y)
        self.labels = labels^
        self.readings = readings^
        self.prefixes = prefixes^
        self.index = index^
        self.tail = tail^
        self.head = head^

    def size(self) -> Int:
        return len(self.labels)
