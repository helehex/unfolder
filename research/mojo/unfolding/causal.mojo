"""The causal graph of a set of histories (docs/rule/causal.md, section 1).

An event is an edge of a graph, made by a step of a walk on the graph before,
or a jump: the empty walk that starts a new graph. A step (u, d) to (v, d + 1)
needs two things:

- the walk at its tip: all the events of one path of length d to u, and the jump
  before them;
- the thing walked: the edge u v of the graph before. A stay walks no edge, and
  its vertex is already needed by the walk that reached it.

A jump from a node needs one of the events that made the node.
"""

from unfolding.history import Step, next_step


struct Event(Copyable, Movable):
    var graph: Int
    """Which graph of `Causal.graphs` this is an edge of."""
    var level: Int
    """k for an edge of a G_k, or for the jump that starts one."""
    var tail: Int
    """The node left: of this graph, or for a jump of the graph before."""
    var head: Int
    """The node made, of this graph."""
    var jump: Bool
    var time: Int
    var walked: Int
    """The event that made the edge walked, or -1."""
    var after: List[List[Int]]
    """Alternatives: every event of one of these lists has happened."""

    def __init__(out self, graph: Int, level: Int, tail: Int, head: Int, time: Int):
        self.graph = graph
        self.level = level
        self.tail = tail
        self.head = head
        self.jump = False
        self.time = time
        self.walked = -1
        self.after = List[List[Int]]()


def _within(a: List[Int], b: List[Int]) -> Bool:
    if len(a) > len(b):
        return False
    for x in a:
        if x not in b:
            return False
    return True


def _keep_smallest(mut sets: List[List[Int]], new: List[Int]):
    """Adds `new`, unless it holds a set already there; drops those holding it."""
    for old in sets:
        if _within(old, new):
            return
    var out = List[List[Int]]()
    for old in sets:
        if not _within(new, old):
            out.append(old.copy())
    out.append(new.copy())
    sets = out^


def _either_with(a: List[List[Int]], b: List[List[Int]]) -> List[List[Int]]:
    """One set of `a` together with one of `b`, the smallest ways to."""
    var out = List[List[Int]]()
    for x in a:
        for y in b:
            var both = x.copy()
            for f in y:
                if f not in both:
                    both.append(f)
            _keep_smallest(out, both)
    return out^


def _adding(sets: List[List[Int]], e: Int) -> List[List[Int]]:
    """Each set with e."""
    var out = List[List[Int]]()
    for set in sets:
        var with_e = set.copy()
        if e not in with_e:
            with_e.append(e)
        out.append(with_e^)
    return out^


struct Causal(Movable):
    """The events of a tree of histories. Histories that begin alike share the
    graphs, and so the events, of their common beginning."""

    var events: List[Event]
    """Event 0 is the jump from nothing to the vertex of G1."""
    var graphs: List[Step]
    var parent: List[Int]
    """The graph each graph was unfolded from, -1 for G1."""
    var root: List[Int]
    """The root it was unfolded about, a node of the parent."""
    var level: List[Int]
    var made: List[List[List[Int]]]
    """`made[g][v]`: the events that make node v of graph g."""
    var edge: List[Dict[Int, Int]]
    """`edge[g][a * size + b]`: the event of the edge of g from a down to b."""

    def __init__(out self):
        """G1."""
        var start = Event(0, 1, -1, 0, 0)
        start.jump = True
        self.events = [start^]
        self.graphs = [Step()]
        self.parent = [-1]
        self.root = [-1]
        self.level = [1]
        self.made = [[[0]]]
        self.edge = [Dict[Int, Int]()]

    def unfold(mut self, p: Int, root: Int) raises -> Int:
        """Adds U(graph p, root) and its events. Returns the graph's number."""
        var below = self.graphs[p].copy()
        var g = next_step(below, root)
        var at = len(self.graphs)
        var level = self.level[p] + 1

        var node = Dict[Int, Int]()
        for v in range(g.size()):
            node[g.depth[v] * below.size() + g.column[v]] = v
        var top = node[root]

        var made = List[List[Int]](length=g.size(), fill=List[Int]())
        var jump = Event(at, level, root, top, g.time(top))
        jump.jump = True
        for m in self.made[p][root]:
            jump.after.append([m])
        made[top].append(len(self.events))
        var first = len(self.events)
        self.events.append(jump^)

        var edge = Dict[Int, Int]()
        for e in range(len(g.tail)):
            var a = g.tail[e]
            var b = g.head[e]
            if g.depth[a] > g.depth[b]:
                a, b = b, a
            var event = Event(at, level, a, b, g.time(b))
            var x = g.column[a]
            var y = g.column[b]
            if x != y:
                var key = x * below.size() + y
                if key not in self.edge[p]:
                    key = y * below.size() + x
                event.walked = self.edge[p][key]
            edge[a * g.size() + b] = len(self.events)
            made[b].append(len(self.events))
            self.events.append(event^)

        # every path from the root, and the events it takes
        var graph = below.graph()
        var used = List[Bool](length=below.size(), fill=False)
        used[root] = True
        var taken: List[Int] = [first]
        self._walk(graph.adj, root, node, edge, g.size(), below.size(), used, taken)

        self.graphs.append(g^)
        self.parent.append(p)
        self.root.append(root)
        self.level.append(level)
        self.made.append(made^)
        self.edge.append(edge^)
        return at

    def _walk(
        mut self, adj: List[List[Int]], u: Int, node: Dict[Int, Int],
        edge: Dict[Int, Int], size: Int, width: Int,
        mut used: List[Bool], mut taken: List[Int],
    ) raises:
        """Each step from u, a stay or a move, is an event after the path to u."""
        var d = len(taken) - 1
        var tip = node[d * width + u]
        var next = adj[u].copy()
        next.append(u)
        for v in next:
            var e = edge[tip * size + node[(d + 1) * width + v]]
            if taken not in self.events[e].after:
                self.events[e].after.append(taken.copy())
            if not used[v]:
                used[v] = True
                taken.append(e)
                self._walk(adj, v, node, edge, size, width, used, taken)
                _ = taken.pop()
                used[v] = False

    def every(mut self, levels: Int) raises:
        """Every choice of roots, up to the graphs G_levels."""
        var g = 0
        while g < len(self.graphs):
            if self.level[g] < levels:
                for root in range(self.graphs[g].size()):
                    _ = self.unfold(g, root)
            g += 1

    def in_time(self) -> List[Int]:
        """The events, every cause before what needs it."""
        var last = 0
        for e in self.events:
            last = max(last, e.time)
        var out = List[Int]()
        for t in range(last + 1):
            for i in range(len(self.events)):
                if self.events[i].time == t:
                    out.append(i)
        return out^

    def before(self, necessary: Bool = True) -> List[List[Bool]]:
        """`before()[e][f]`: f is e or comes before it. Necessary: however e is
        caused. Otherwise: in some way of causing it."""
        var n = len(self.events)
        var out = List[List[Bool]](length=n, fill=List[Bool]())
        for i in self.in_time():
            ref e = self.events[i]
            var row = List[Bool](length=n, fill=necessary and len(e.after) > 0)
            for way in e.after:
                var has = List[Bool](length=n, fill=False)
                for f in way:
                    for k in range(n):
                        has[k] = has[k] or out[f][k]
                for k in range(n):
                    row[k] = (row[k] and has[k]) if necessary else (row[k] or has[k])
            if e.walked >= 0:
                for k in range(n):
                    row[k] = row[k] or out[e.walked][k]
            row[i] = True
            out[i] = row^
        return out^

    def makings(self) -> List[List[List[Int]]]:
        """`makings()[e]`: every smallest set of edges of the graphs before with
        which e's edge is made. A walk on the graph before makes it, to x and then
        on to y: the edges it crosses, and in turn what makes each of those. The
        events of e's own graph along that walk come with it and are not
        needed."""
        var out = List[List[List[Int]]](length=len(self.events), fill=List[List[Int]]())
        for i in self.in_time():
            ref e = self.events[i]
            if e.jump:
                out[i] = [List[Int]()]
                continue
            var found = List[List[Int]]()
            for way in e.after:
                var sets: List[List[Int]] = [List[Int]()]
                for f in way + [i]:
                    var w = self.events[f].walked
                    if w >= 0:
                        sets = _either_with(sets, _adding(out[w], w))
                for set in sets:
                    _keep_smallest(found, set)
            out[i] = found^
        return out^

    def enabling(self, taken: List[Int], makings: List[List[List[Int]]]) -> List[List[Int]]:
        """Every smallest set of events with which the walk that took `taken`,
        one event a move, can be made (its minimal enablings): its own steps and
        jumps, the start from nothing, and what makes each edge of G it walks
        along, either way round."""
        var own: List[Int] = [0]
        for e in taken:
            if e not in own:
                own.append(e)
        var sets: List[List[Int]] = [own^]
        for e in taken:
            sets = _either_with(sets, makings[e])
        return sets^

    def grounded(self, sets: List[List[Int]]) -> List[List[Int]]:
        """Every smallest causal graph holding one of the walk's enablings: the
        enabling and, for each node a step is taken from, one path that makes
        it, where every node but [] has its cause. An enabling leaves these
        steps out; they need no edge of a lower graph that it does not hold,
        but where several paths will do there is a graph for each."""
        var open = sets.copy()
        var found = List[List[Int]]()
        while open:
            var set = open.pop()
            var covered = False
            for smaller in found:
                covered = covered or _within(smaller, set)
            if covered:
                continue
            var uncaused = self._uncaused(set)
            if uncaused < 0:
                _keep_smallest(found, set)
                continue
            ref e = self.events[uncaused]
            for way in e.after:
                var more = set.copy()
                for f in way:
                    if f not in more:
                        more.append(f)
                if e.walked >= 0 and e.walked not in more:
                    more.append(e.walked)
                open.append(more^)
        return found^

    def _uncaused(self, set: List[Int]) -> Int:
        """An event of the set that cannot happen with the set alone, or -1."""
        for i in set:
            ref e = self.events[i]
            # only the jump from nothing has no way before it
            var caused = not e.after
            for way in e.after:
                var held = True
                for f in way:
                    held = held and f in set
                caused = caused or held
            if not caused or (e.walked >= 0 and e.walked not in set):
                return i
        return -1

    def smallest(self) -> List[List[List[Int]]]:
        """`smallest()[e]`: the smallest enablings over every walk that ends by
        making e, also one along a path that no single walk on the graph before
        took."""
        var makings = self.makings()
        var out = List[List[List[Int]]](length=len(self.events), fill=List[List[Int]]())
        out[0] = [[0]]
        for i in self.in_time():
            if i == 0:
                continue
            ref e = self.events[i]
            # after a jump: the ways to any event that made the node left.
            # After a step: the jump the path started with, then the path.
            for way in e.after:
                var sets = _adding(out[way[0]], i)
                if not e.jump:
                    for k in range(1, len(way)):
                        sets = _either_with(_adding(sets, way[k]), makings[way[k]])
                    sets = _either_with(sets, makings[i])
                for set in sets:
                    _keep_smallest(out[i], set)
        return out^

    def follow(mut self, walk: List[List[Int]]) raises -> List[Int]:
        """The events a walk of the total unfolding takes, one for each move,
        given the labels it passes (lazy.mojo). Unfolds the graphs of its
        history where they are missing, and raises if it is not a walk: it
        starts at [], jumps onto G1, and on U(G, x) goes one row down at a time
        along a path of G, up to its first repeat, or jumps from where it
        stands."""
        if len(walk) == 0 or len(walk[0]) != 0:
            raise Error("a walk starts at []")
        var g = 0
        var at = 0
        var used = List[Int]()  # the vertices of G the walk has been over
        var repeated = True  # [] has no step, only the jump
        var out = List[Int]()
        for i in range(1, len(walk)):
            var event = -1
            if len(walk[i]) > len(walk[i - 1]):
                var child = -1
                for c in range(len(self.graphs)):
                    if self.parent[c] == g and self.root[c] == at:
                        child = c
                g = child if child >= 0 else self.unfold(g, at)
                at = self.graphs[g].node(walk[i])
                if at < 0 or self.graphs[g].depth[at] != 0:
                    raise Error("move " + String(i) + " jumps elsewhere")
                for e in self.made[g][at]:
                    if self.events[e].jump:
                        event = e
                used = [self.graphs[g].column[at]]
                repeated = False
            else:
                var v = self.graphs[g].node(walk[i])
                if v < 0:
                    raise Error("move " + String(i) + " leaves the walk's graph")
                if repeated:
                    raise Error("move " + String(i) + " steps on after a repeat")
                var key = at * self.graphs[g].size() + v
                if key not in self.edge[g]:
                    raise Error("move " + String(i) + " is not a step down")
                event = self.edge[g][key]
                var vertex = self.graphs[g].column[v]
                repeated = vertex in used
                used.append(vertex)
                at = v
            out.append(event)
        return out^

    def past(self, taken: List[Int], necessary: Bool = True) -> List[Int]:
        """For each event, the first of the steps in `taken` after which the walk
        needs it, counting from 1, or 0: in every enabling of the walk so far if
        `necessary`, else in some."""
        var makings = self.makings()
        var first = List[Int](length=len(self.events), fill=0)
        for n in range(len(taken)):
            var walked = List[Int]()
            for k in range(n + 1):
                walked.append(taken[k])
            var sets = self.enabling(walked, makings)
            for f in range(len(self.events)):
                var found = 0
                for set in sets:
                    found += Int(f in set)
                var needed = found == len(sets) if necessary else found > 0
                if needed and first[f] == 0:
                    first[f] = n + 1
        return first^

    def birth(self, i: Int) -> Int:
        """The stay at the top of the chain of edges walked from event i: each
        step's edge walks one edge of the graph before, down to one made by
        staying. The vertex stayed on is the birth node of them all
        (total.birth_node). A jump walks nothing."""
        var e = i
        while self.events[e].walked >= 0:
            e = self.events[e].walked
        return e

    def forwards(self, i: Int) -> Bool:
        """Whether the birth arrow of event i's edge points from its tail to its
        head: at the first entry where the two labels differ, the head's is the
        larger. It points as the edge walked does, so it can point back in time."""
        ref e = self.events[i]
        if e.jump:
            return True
        ref times = self.graphs[e.graph].times
        for k in range(len(times[e.tail])):
            if times[e.tail][k] != times[e.head][k]:
                return times[e.tail][k] < times[e.head][k]
        return True

    def names(self, i: Int) raises -> Tuple[String, String]:
        """The labels [x][y] of event i, along its birth arrow."""
        ref e = self.events[i]
        var from_ = String("nothing")
        if i:
            var g = self.parent[e.graph] if e.jump else e.graph
            from_ = self.graphs[g].label(e.tail)
        var to = self.graphs[e.graph].label(e.head)
        if not self.forwards(i):
            return (to, from_)
        return (from_, to)

    def ends_walk(self, i: Int) -> Bool:
        """Whether the walk is a lasso after event i, so it can only jump."""
        return not self.graphs[self.events[i].graph].alive[self.events[i].head]

    def following(self) -> List[List[Int]]:
        """`following()[f]`: the events that can come next on a walk after f."""
        var out = List[List[Int]](length=len(self.events), fill=List[Int]())
        for j in range(len(self.events)):
            for f in self.tips(j):
                out[f].append(j)
        return out^

    def classes(self) raises -> List[Int]:
        """A number for each event, the same for events that one box can stand
        for: the same label, open or ended, the same classes can follow, and the
        same class is walked (bisimulation). Merging by class adds no chain of
        events that no walk takes, and loses none. The label alone does both."""
        var n = len(self.events)
        var following = self.following()
        var out = List[Int](length=n, fill=0)
        var count = 0
        while True:
            var ids = Dict[String, Int]()
            var new = List[Int](length=n, fill=0)
            for i in range(n):
                ref e = self.events[i]
                var names = self.names(i)
                var key = String(e.jump, names[0], names[1], self.ends_walk(i), ":")
                var after = List[Int]()
                for j in following[i]:
                    if out[j] not in after:
                        after.append(out[j])
                sort(after)
                for c in after:
                    key += String(c, ",")
                if e.walked >= 0:
                    key += String(" walked ", out[e.walked])
                if key not in ids:
                    ids[key] = len(ids)
                new[i] = ids[key]
            out = new^
            # a round that splits nothing is the last
            if len(ids) == count:
                return out^
            count = len(ids)

    def enabled(self, made: List[Bool]) -> List[Int]:
        """The events open once those marked in `made` have happened: not made,
        with the edge walked made, and every step and jump of one way there."""
        var out = List[Int]()
        for i in range(len(self.events)):
            ref e = self.events[i]
            if made[i] or (e.walked >= 0 and not made[e.walked]):
                continue
            var reached = i == 0
            for way in e.after:
                var all = True
                for f in way:
                    all = all and made[f]
                reached = reached or all
            if reached:
                out.append(i)
        return out^

    def tips(self, i: Int) -> List[Int]:
        """The events that can be the last thing before event i on its walk."""
        var out = List[Int]()
        for way in self.events[i].after:
            var last = way[len(way) - 1]
            if last not in out:
                out.append(last)
        return out^

    def walked_is_implied(self, i: Int, must: List[List[Bool]]) -> Bool:
        """Whether every walk to event i has already needed the edge it walks."""
        var w = self.events[i].walked
        if w < 0:
            return False
        for way in self.events[i].after:
            var has = False
            for f in way:
                has = has or must[f][w]
            if not has:
                return False
        return True
