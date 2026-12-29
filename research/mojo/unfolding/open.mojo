"""The causal graph made one event at a time (docs/rule/causal.md, "One event at
a time"), with no graph built beyond the events made.

A graph is one history's U(H, r), H the graph before it and r a node of H, and
holds only the edges made so far. Its node (u, d) is the vertex u of H at depth
d. An event is open when a walk to its tail is made and, unless it is a stay or
a jump, the edge of H it walks. Events of different histories are different, as
in causal.mojo.
"""


from std.random import random_ui64


struct Event(Copyable, Movable):
    var graph: Int
    """The graph the event is in. For a jump, the graph it starts."""
    var tail: Int
    """The node left: of this graph, or for a jump of the graph before."""
    var head: Int
    """The node made, of this graph."""
    var jump: Bool
    var tip: Int
    """The event before this one on a walk to it, or -1 after [] itself."""
    var walked: Int
    """The event that made the edge walked, or -1."""
    var time: Int

    def __init__(out self, graph: Int, tail: Int, head: Int, jump: Bool, tip: Int, walked: Int, time: Int):
        self.graph = graph
        self.tail = tail
        self.head = head
        self.jump = jump
        self.tip = tip
        self.walked = walked
        self.time = time


struct Partial(Copyable, Movable):
    """One graph, as far as it has been made."""

    var parent: Int
    var root: Int
    """The node of the parent it was unfolded about."""
    var level: Int
    """k of G_k."""
    var time: Int
    """The time of its root."""
    var vertex: List[Int]
    """`vertex[v]`: the node of the parent under node v. Node 0 is the root."""
    var depth: List[Int]
    var index: Dict[String, Int]
    var into: List[Int]
    """`into[v]`: the first event that made node v, or -1."""
    var near: List[List[Int]]
    """`near[v]`: the nodes joined to v by a made edge."""
    var edges: Dict[String, Int]
    """The event of each made edge, keyed by its two nodes, shallower first."""

    def __init__(out self, parent: Int, root: Int, level: Int, time: Int):
        self.parent = parent
        self.root = root
        self.level = level
        self.time = time
        self.vertex = List[Int]()
        self.depth = List[Int]()
        self.index = Dict[String, Int]()
        self.into = List[Int]()
        self.near = List[List[Int]]()
        self.edges = Dict[String, Int]()

    def node(mut self, vertex: Int, depth: Int) raises -> Int:
        var key = String(vertex, " ", depth)
        if key not in self.index:
            self.index[key] = len(self.vertex)
            self.vertex.append(vertex)
            self.depth.append(depth)
            self.into.append(-1)
            self.near.append(List[Int]())
        return self.index[key]

    def edge(self, a: Int, b: Int) raises -> Int:
        """The event of the edge between a and b, or -1."""
        var key = String(a, " ", b)
        if key in self.edges:
            return self.edges[key]
        key = String(b, " ", a)
        return self.edges[key] if key in self.edges else -1


struct Open(Copyable, Movable):
    """An open event, its nodes named by vertex and depth so that making the
    list changes nothing."""

    var graph: Int
    """The graph of a step; for a jump, the graph jumped from."""
    var jump: Bool
    var from_: Int
    """The node left, of `graph`."""
    var to: Int
    """For a step, the node of the graph before under the node made."""
    var tip: Int
    var walked: Int

    def __init__(out self, graph: Int, jump: Bool, from_: Int, to: Int, tip: Int, walked: Int):
        self.graph = graph
        self.jump = jump
        self.from_ = from_
        self.to = to
        self.tip = tip
        self.walked = walked


struct Configuration(Copyable, Movable):
    """The events made. It starts with [] alone, the vertex of G1."""

    var graphs: List[Partial]
    var events: List[Event]
    var jumped: Dict[String, Int]
    """The graph started by the jump from each node, keyed "graph node"."""
    var levels: Int
    """No graph past G_levels is started; 0 for no limit."""

    def __init__(out self, levels: Int = 0) raises:
        self.graphs = List[Partial]()
        self.events = List[Event]()
        self.jumped = Dict[String, Int]()
        self.levels = levels
        var first = Partial(-1, -1, 1, 0)
        _ = first.node(0, 0)
        self.graphs.append(first^)

    def open(self) raises -> List[Open]:
        """Every open event, each once."""
        var out = List[Open]()
        for g in range(len(self.graphs)):
            ref graph = self.graphs[g]
            # the jump from each node made, and from [] itself
            if not self.levels or graph.level < self.levels:
                for v in range(len(graph.vertex)):
                    if (graph.into[v] >= 0 or g == 0) and String(g, " ", v) not in self.jumped:
                        out.append(Open(g, True, v, -1, graph.into[v], -1))
            if g > 0:
                var path: List[Int] = [graph.root]
                var seen = Dict[String, Bool]()
                # the jump that started the graph is the walk to its root
                self._walk(g, 0, self._jump_of(g), path, seen, out)
        return out^

    def _jump_of(self, g: Int) raises -> Int:
        """The jump that started graph g."""
        for i in range(len(self.events)):
            if self.events[i].jump and self.events[i].graph == g:
                return i
        raise Error("no jump starts this graph")

    def _walk(
        self, g: Int, at: Int, tip: Int, mut path: List[Int],
        mut seen: Dict[String, Bool], mut out: List[Open],
    ) raises:
        """Follows the made walks of graph g, at node `at` after `path` in the
        graph before, and lists the steps not made."""
        ref graph = self.graphs[g]
        ref below = self.graphs[graph.parent]
        var u = path[len(path) - 1]
        var d = len(path) - 1
        var next = below.near[u].copy()
        next.append(u)  # a stay
        for w in next:
            var key = String(w, " ", d + 1)
            var head = graph.index[key] if key in graph.index else -1
            var made = graph.edge(at, head) if head >= 0 else -1
            if made < 0:
                var step = String(at, " ", w)
                if step not in seen:
                    seen[step] = True
                    out.append(Open(g, False, at, w, tip, below.edge(u, w) if w != u else -1))
            elif w not in path:
                path.append(w)
                self._walk(g, head, made, path, seen, out)
                _ = path.pop()

    def make(mut self, pick: Open) raises -> Int:
        """Makes an open event and returns its number."""
        var e = len(self.events)
        if pick.jump:
            var level = self.graphs[pick.graph].level + 1
            var time = self.time_of(pick.graph, pick.from_) + 1
            var g = len(self.graphs)
            var next = Partial(pick.graph, pick.from_, level, time)
            var top = next.node(pick.from_, 0)
            next.into[top] = e
            self.graphs.append(next^)
            self.jumped[String(pick.graph, " ", pick.from_)] = g
            self.events.append(Event(g, pick.from_, top, True, pick.tip, -1, time))
        else:
            ref graph = self.graphs[pick.graph]
            var d = graph.depth[pick.from_] + 1
            var head = graph.node(pick.to, d)
            graph.edges[String(pick.from_, " ", head)] = e
            graph.near[pick.from_].append(head)
            graph.near[head].append(pick.from_)
            if graph.into[head] < 0:
                graph.into[head] = e
            self.events.append(Event(pick.graph, pick.from_, head, False, pick.tip, pick.walked, graph.time + d))
        return e

    def pick_evenly(mut self, picks: Int) raises:
        """Makes `picks` events, each even among those then open. The caller
        seeds the generator."""
        for _ in range(picks):
            var open = self.open()
            _ = self.make(open[Int(random_ui64(0, UInt64(len(open) - 1)))])

    def times(self, g: Int, v: Int) -> List[Int]:
        """The list of times of node v of graph g: its point in the lattice."""
        var out = List[Int]()
        var graph = g
        var node = v
        while graph > 0:
            out.append(self.time_of(graph, node))
            node = self.graphs[graph].vertex[node]
            graph = self.graphs[graph].parent
        out.reverse()
        return out^

    def time_of(self, g: Int, v: Int) -> Int:
        """The time of node v of graph g, the last entry of its label."""
        return 0 if g == 0 else self.graphs[g].time + self.graphs[g].depth[v]

    def label(self, g: Int, v: Int) -> String:
        """Node v of graph g as a list of times, such as [2,3,4]."""
        var times = self.times(g, v)
        var out = String("[")
        for i in range(len(times)):
            out += ("," if i else "") + String(times[i])
        return out + "]"

    def history(self, g: Int) -> String:
        """The roots that lead to graph g, as labels."""
        if g == 0:
            return ""
        ref graph = self.graphs[g]
        return self.history(graph.parent) + self.label(graph.parent, graph.root) + ";"

    def name(self, e: Int) -> String:
        """Event e: its history, then the labels [x][y]."""
        ref event = self.events[e]
        var from_ = self.graphs[event.graph].parent if event.jump else event.graph
        return self.history(event.graph) + " " + self.label(from_, event.tail) + self.label(event.graph, event.head)
