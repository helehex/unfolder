"""The causal order within one minimal enabling (docs/causal.md): which of its
events each one cannot do without, and its direct causes, the pairs of the order
with nothing between (the covering relation). Drawing programs draw these; they
decide nothing about causes themselves.

An event is needed by another if, without it, that edge is no longer made, or is
cut off from the root of its graph.
"""

from unfolding.causal import Causal


struct Order(Movable):
    """Sets are over the positions of the events in `events`."""

    var events: List[Int]
    var at: Dict[Int, Int]
    var needs: List[List[Bool]]
    """`needs[i][x]`: the event at x is needed by the event at i."""

    def __init__(out self, q: Causal, set: List[Int], makings: List[List[List[Int]]]) raises:
        """What the existence of each event needs. Starts from "everything" and
        takes away what some way round does not need, until nothing changes."""
        self.events = set.copy()
        self.at = Dict[Int, Int]()
        var n = len(set)
        for i in range(n):
            self.at[set[i]] = i
        self.needs = List[List[Bool]](length=n, fill=List[Bool](length=n, fill=True))

        var jump = Dict[Int, Int]()  # the position of each graph's jump
        for i in range(n):
            if q.events[set[i]].jump:
                jump[q.events[set[i]].graph] = i
        var node = Dict[Int, List[Bool]]()  # what reaching a node needs
        for f in set:
            ref e = q.events[f]
            if not e.jump:
                node[_key(q, e.graph, e.tail)] = List[Bool](length=n, fill=True)
                node[_key(q, e.graph, e.head)] = List[Bool](length=n, fill=True)
        for entry in jump.items():
            var g = entry.key
            ref j = q.events[set[entry.value]]
            node[_key(q, g, j.head)] = List[Bool](length=n, fill=True)

        var changed = True
        while changed:
            changed = False
            # a node: its graph's jump at the root, else any one edge into it
            for entry in node.items():
                var g = entry.key // len(q.events)
                var v = entry.key % len(q.events)
                var found = List[Bool](length=n, fill=True)
                if g not in jump:  # G1, one node, there from the start
                    found = self._with(self.at[0])
                elif q.events[set[jump[g]]].head == v:
                    found = self._with(jump[g])
                else:
                    for i in range(n):
                        ref e = q.events[set[i]]
                        if e.jump or e.graph != g or v != e.tail and v != e.head:
                            continue
                        var other = e.tail if v == e.head else e.head
                        var way = self._with(i)
                        ref there = node[_key(q, g, other)]
                        for x in range(n):
                            found[x] = found[x] and (way[x] or there[x])
                for x in range(n):
                    if node[entry.key][x] != found[x]:
                        node[entry.key][x] = found[x]
                        changed = True
            # an event: what makes it, and what reaches one of its ends
            for i in range(n):
                var f = set[i]
                ref e = q.events[f]
                var found = List[Bool](length=n, fill=False)
                if f and e.jump:
                    found = node[_key(q, q.parent[e.graph], e.tail)].copy()
                elif f:
                    found = self._making(makings[f])
                    ref a = node[_key(q, e.graph, e.tail)]
                    ref b = node[_key(q, e.graph, e.head)]
                    for x in range(n):
                        found[x] = found[x] or a[x] and b[x]
                found[i] = False
                for x in range(n):
                    if self.needs[i][x] != found[x]:
                        self.needs[i][x] = found[x]
                        changed = True

    def _with(self, i: Int) -> List[Bool]:
        """The event at i and all it needs."""
        var out = self.needs[i].copy()
        out[i] = True
        return out^

    def _making(self, ways: List[List[Int]]) raises -> List[Bool]:
        """What every way of making an edge out of these events needs."""
        var n = len(self.events)
        var out = List[Bool](length=n, fill=True)
        for way in ways:
            var has = List[Bool](length=n, fill=False)
            var inside = True
            for f in way:
                if f not in self.at:
                    inside = False
                    break
                var with_f = self._with(self.at[f])
                for x in range(n):
                    has[x] = has[x] or with_f[x]
            if inside:
                for x in range(n):
                    out[x] = out[x] and has[x]
        return out^

    def direct(self, taken: List[Int]) raises -> List[List[Int]]:
        """For each position, the positions of its direct causes in the walk that
        took `taken`: what it needs, each step also the step before it, less
        everything another cause already needs."""
        var n = len(self.events)
        var order = self.needs.copy()
        for s in range(1, len(taken)):
            order[self.at[taken[s]]][self.at[taken[s - 1]]] = True
        for k in range(n):
            for i in range(n):
                if order[i][k]:
                    for x in range(n):
                        order[i][x] = order[i][x] or order[k][x]
        var out = List[List[Int]](length=n, fill=List[Int]())
        for i in range(n):
            for x in range(n):
                var covered = not order[i][x]
                for y in range(n):
                    covered = covered or order[i][y] and order[y][x]
                if not covered:
                    out[i].append(x)
        return out^


def _key(q: Causal, g: Int, v: Int) -> Int:
    """One number for node v of graph g: no graph has more nodes than there are
    events."""
    return g * len(q.events) + v
