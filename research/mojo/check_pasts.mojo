"""The causal past of a walk, rebuilt from the definition alone, against
unfolding/causal.mojo, whose graphs, causes and search this uses none of until
the comparison.

An event is a step (one edge of one graph) or a jump (which starts a graph). A
set of events is a causal graph if each can happen using only events of the set:

- jump into U(G, x): G is there, and x is its root or an event of G arrives at x;
- step (u, d) to (w, d+1): the set holds a path of events from the root to
  (u, d) that projects to a path of G, and G has its edges and the edge u w.

The causal pasts of a walk are the smallest such sets holding its events. Every
walk to G5 is compared with the library; every walk to G6 of at most 9 moves
shows where one enabling gives two causal graphs.

    mojo run -I mojo mojo/check_pasts.mojo
"""

from std.testing import assert_equal, assert_true

from unfolding.causal import Causal


struct Graph(Copyable, Movable):
    var parent: Int
    var root: Int
    var level: Int
    var v: List[Int]
    var d: List[Int]
    var adj: List[List[Int]]
    var out: List[List[Int]]  # events leaving each node
    var into: List[List[Int]]  # events arriving at each node
    var edge: Dict[Int, Int]  # p * 100000 + q -> event that makes the edge
    var children: List[Int]
    var jump: Int  # the event that starts this graph

    def __init__(out self, parent: Int, root: Int, level: Int):
        self.parent = parent
        self.root = root
        self.level = level
        self.v = List[Int]()
        self.d = List[Int]()
        self.adj = List[List[Int]]()
        self.out = List[List[Int]]()
        self.into = List[List[Int]]()
        self.edge = Dict[Int, Int]()
        self.children = List[Int]()
        self.jump = -1

    def node(mut self, v: Int, d: Int, mut index: Dict[Int, Int]) raises -> Int:
        var key = v * 1000 + d
        if key in index:
            return index[key]
        var n = len(self.v)
        index[key] = n
        self.v.append(v)
        self.d.append(d)
        self.adj.append(List[Int]())
        self.out.append(List[Int]())
        self.into.append(List[Int]())
        self.children.append(-1)
        return n


struct World(Movable):
    var graphs: List[Graph]
    var ev_graph: List[Int]
    var ev_from: List[Int]  # -1 for a jump
    var ev_to: List[Int]

    def __init__(out self):
        self.graphs = List[Graph]()
        self.ev_graph = List[Int]()
        self.ev_from = List[Int]()
        self.ev_to = List[Int]()

    def event(mut self, g: Int, a: Int, b: Int) -> Int:
        self.ev_graph.append(g)
        self.ev_from.append(a)
        self.ev_to.append(b)
        return len(self.ev_graph) - 1

    def start(mut self) raises:
        """G1: one node, entered by the jump from []."""
        var g = Graph(-1, -1, 1)
        var index = Dict[Int, Int]()
        _ = g.node(0, 0, index)
        g.jump = self.event(0, -1, 0)
        self.graphs.append(g^)

    def child(mut self, gi: Int, x: Int) raises -> Int:
        """U(G, x): every path of G from x, one step more, equal (end, length) merged."""
        if self.graphs[gi].children[x] >= 0:
            return self.graphs[gi].children[x]
        var id = len(self.graphs)
        var h = Graph(gi, x, self.graphs[gi].level + 1)
        h.jump = self.event(id, -1, 0)
        var index = Dict[Int, Int]()
        _ = h.node(x, 0, index)
        var path = List[Int]()
        path.append(x)
        self.walk(gi, id, h, index, path)
        self.graphs.append(h^)
        self.graphs[gi].children[x] = id
        return id

    def walk(
        mut self, gi: Int, id: Int, mut h: Graph, mut index: Dict[Int, Int],
        mut path: List[Int],
    ) raises:
        var u = path[len(path) - 1]
        var d = len(path) - 1
        var a = h.node(u, d, index)
        var next = self.graphs[gi].adj[u].copy()
        next.append(u)
        for w in next:
            var b = h.node(w, d + 1, index)
            var key = a * 100000 + b
            if key not in h.edge:
                var e = self.event(id, a, b)
                h.edge[key] = e
                h.edge[b * 100000 + a] = e
                h.adj[a].append(b)
                h.adj[b].append(a)
                h.out[a].append(e)
                h.into[b].append(e)
            if w not in path:
                path.append(w)
                self.walk(gi, id, h, index, path)
                _ = path.pop()

    def label(self, g: Int, n: Int) -> List[Int]:
        ref graph = self.graphs[g]
        if graph.parent < 0:
            return List[Int]()
        var y = self.label(graph.parent, graph.root)
        var t = 1
        if len(y) > 0:
            t = y[len(y) - 1] + 1
        var out = self.label(graph.parent, graph.v[n])
        out.append(t + graph.d[n])
        return out^


# ---- antichains of event sets ------------------------------------------------


def join(a: List[Int], b: List[Int]) -> List[Int]:
    var out = List[Int](capacity=len(a) + len(b))
    var i = 0
    var j = 0
    while i < len(a) and j < len(b):
        if a[i] < b[j]:
            out.append(a[i])
            i += 1
        elif b[j] < a[i]:
            out.append(b[j])
            j += 1
        else:
            out.append(a[i])
            i += 1
            j += 1
    while i < len(a):
        out.append(a[i])
        i += 1
    while j < len(b):
        out.append(b[j])
        j += 1
    return out^


def subset(a: List[Int], b: List[Int]) -> Bool:
    if len(a) > len(b):
        return False
    var j = 0
    for x in a:
        while j < len(b) and b[j] < x:
            j += 1
        if j == len(b) or b[j] != x:
            return False
        j += 1
    return True


def add(mut family: List[List[Int]], var s: List[Int]):
    """Keep only the minimal sets."""
    for t in family:
        if subset(t, s):
            return
    var keep = List[List[Int]]()
    for t in family:
        if not subset(s, t):
            keep.append(t.copy())
    keep.append(s^)
    family = keep^


def product(a: List[List[Int]], b: List[List[Int]]) -> List[List[Int]]:
    var out = List[List[Int]]()
    for x in a:
        for y in b:
            add(out, join(x, y))
    return out^


def single(e: Int) -> List[List[Int]]:
    var s = List[Int]()
    s.append(e)
    var out = List[List[Int]]()
    out.append(s^)
    return out^


struct Pasts(Movable):
    var step_memo: Dict[Int, List[List[Int]]]
    var node_memo: Dict[Int, List[List[Int]]]

    def __init__(out self):
        self.step_memo = Dict[Int, List[List[Int]]]()
        self.node_memo = Dict[Int, List[List[Int]]]()

    def exists(mut self, w: World, g: Int) raises -> List[List[Int]]:
        ref graph = w.graphs[g]
        if graph.parent < 0:
            return single(graph.jump)
        var below = self.node(w, graph.parent, graph.root)
        return product(single(graph.jump), below)

    def node(mut self, w: World, g: Int, n: Int) raises -> List[List[Int]]:
        """Some walk has stood at node n of g (path or lasso end)."""
        var key = g * 100000 + n
        if key in self.node_memo:
            return self.node_memo[key].copy()
        var out = List[List[Int]]()
        if n == 0:
            out = self.exists(w, g)
        else:
            for e in w.graphs[g].into[n]:
                for s in self.step(w, e):
                    add(out, s.copy())
        self.node_memo[key] = out.copy()
        return out^

    def edge(mut self, w: World, g: Int, p: Int, q: Int) raises -> List[List[Int]]:
        return self.step(w, w.graphs[g].edge[p * 100000 + q])

    def step(mut self, w: World, e: Int) raises -> List[List[Int]]:
        if e in self.step_memo:
            return self.step_memo[e].copy()
        var g = w.ev_graph[e]
        var a = w.ev_from[e]
        var b = w.ev_to[e]
        ref graph = w.graphs[g]
        var gi = graph.parent
        var u = graph.v[a]
        var t = graph.v[b]
        var seed = self.exists(w, g)
        if u != t:
            seed = product(seed, self.edge(w, gi, u, t))
        seed = product(seed, single(e))
        var out = List[List[Int]]()
        var path = List[Int]()
        path.append(0)  # nodes of g
        self.paths(w, g, a, path, seed, out)
        self.step_memo[e] = out.copy()
        return out^

    def paths(
        mut self, w: World, g: Int, a: Int, mut path: List[Int],
        have: List[List[Int]], mut out: List[List[Int]],
    ) raises:
        """Every way down g from its root to node a that projects to a path of G."""
        ref graph = w.graphs[g]
        var n = path[len(path) - 1]
        if n == a:
            for s in have:
                add(out, s.copy())
            return
        if graph.d[n] >= graph.d[a]:
            return
        for e in graph.out[n]:
            var m = w.ev_to[e]
            var repeats = False
            for k in path:
                if graph.v[k] == graph.v[m]:
                    repeats = True
                    break
            if repeats:
                continue
            var next = product(have, single(e))
            if graph.v[n] != graph.v[m]:
                next = product(next, self.edge(w, graph.parent, graph.v[n], graph.v[m]))
            path.append(m)
            self.paths(w, g, a, path, next, out)
            _ = path.pop()


# ---- every walk ---------------------------------------------------------------


struct Walks(Movable):
    var events: List[List[Int]]
    """Each walk's events: the jump from nothing, then one for each move."""
    var pasts: List[List[List[Int]]]

    def __init__(out self):
        self.events = List[List[Int]]()
        self.pasts = List[List[List[Int]]]()


def visit(
    mut w: World, mut p: Pasts, mut all_: Walks, g: Int, n: Int, top: Int,
    limit: Int, mut events: List[Int], mut visited: List[Int], closed: Bool,
    family: List[List[Int]],
) raises:
    """The walk standing at node n of g, and every way on up to G_top."""
    all_.events.append(events.copy())
    all_.pasts.append(family.copy())
    if len(events) > limit:
        return
    var level = w.graphs[g].level
    if level > 1 and not closed:
        var parent = w.graphs[g].parent
        var u = w.graphs[g].v[n]
        var out = w.graphs[g].out[n].copy()
        for e in out:
            var m = w.ev_to[e]
            var v = w.graphs[g].v[m]
            var next = product(family, single(e))
            if u != v:
                next = product(next, p.edge(w, parent, u, v))
            var repeats = v in visited
            events.append(e)
            visited.append(v)
            visit(w, p, all_, g, m, top, limit, events, visited, repeats, next)
            _ = visited.pop()
            _ = events.pop()
    if level < top:
        var h = w.child(g, n)
        var e = w.graphs[h].jump
        events.append(e)
        var below: List[Int] = [n]
        visit(w, p, all_, h, 0, top, limit, events, below, False, product(family, single(e)))
        _ = events.pop()


def every_walk_past(mut w: World, top: Int, limit: Int) raises -> Walks:
    """The walks of at most `limit` moves on no graph past G_top."""
    w.start()
    var p = Pasts()
    var all_ = Walks()
    var events: List[Int] = [w.graphs[0].jump]
    var visited = List[Int]()
    visit(w, p, all_, 0, 0, top, limit, events, visited, False, single(w.graphs[0].jump))
    return all_^


# ---- against the library ------------------------------------------------------


def text(a: List[Int]) raises -> String:
    var s = String("[")
    for x in a:
        s += String(x, ",")
    return s + "]"


def history(w: World, g: Int) raises -> String:
    if w.graphs[g].parent < 0:
        return ""
    return history(w, w.graphs[g].parent) + text(w.label(w.graphs[g].parent, w.graphs[g].root))


def lib_history(q: Causal, g: Int) raises -> String:
    if q.parent[g] < 0:
        return ""
    return lib_history(q, q.parent[g]) + text(q.graphs[q.parent[g]].times[q.root[g]])


def my_key(w: World, e: Int) raises -> String:
    var g = w.ev_graph[e]
    if w.ev_from[e] < 0:
        return "J " + history(w, g)
    return history(w, g) + " " + text(w.label(g, w.ev_from[e])) + text(w.label(g, w.ev_to[e]))


def lib_key(q: Causal, e: Int) raises -> String:
    ref ev = q.events[e]
    if ev.jump:
        return "J " + lib_history(q, ev.graph)
    ref t = q.graphs[ev.graph].times
    return lib_history(q, ev.graph) + " " + text(t[ev.tail]) + text(t[ev.head])


def among(s: List[Int], family: List[List[Int]]) -> Bool:
    for t in family:
        if len(s) == len(t) and subset(s, t):
            return True
    return False


def check_library() raises:
    """Every walk to G5 has one causal past, the library's."""
    var w = World()
    var all_ = every_walk_past(w, 5, 1000)

    var q = Causal()
    var lib = Dict[String, Int]()
    lib[""] = 0
    for level in range(2, 6):
        for g in range(len(w.graphs)):
            if w.graphs[g].level == level:
                var parent = w.graphs[g].parent
                var lp = lib[history(w, parent)]
                var root = q.graphs[lp].node(w.label(parent, w.graphs[g].root))
                lib[history(w, g)] = q.unfold(lp, root)
    var by_key = Dict[String, Int]()
    for e in range(len(q.events)):
        by_key[lib_key(q, e)] = e
    assert_equal(len(q.events), len(w.ev_graph))
    var mine_of = List[Int](length=len(q.events), fill=-1)
    var to_lib = List[Int](length=len(w.ev_graph), fill=-1)
    for e in range(len(w.ev_graph)):
        to_lib[e] = by_key[my_key(w, e)]
        mine_of[to_lib[e]] = e

    var makings = q.makings()
    for i in range(len(all_.events)):
        var taken = List[Int]()
        for k in range(1, len(all_.events[i])):
            taken.append(to_lib[all_.events[i][k]])
        var graphs = q.grounded(q.enabling(taken, makings))
        assert_equal(len(graphs), 1)
        assert_equal(len(all_.pasts[i]), 1)
        var theirs = List[Int]()
        for f in graphs[0]:
            theirs.append(mine_of[f])
        sort(theirs)
        assert_true(among(theirs, all_.pasts[i]))
    assert_equal(len(all_.events), 11405)  # with the walk of no moves
    print("to G5: all", len(all_.events), "walks have one causal past, the library's")


def check_two() raises:
    """To G6, the walks with two causal pasts start at 9 moves."""
    var w = World()
    var all_ = every_walk_past(w, 6, 9)
    var two = List[Int](length=10, fill=0)
    for i in range(len(all_.events)):
        two[len(all_.events[i]) - 1] += Int(len(all_.pasts[i]) > 1)
    for moves in range(9):
        assert_equal(two[moves], 0)
    assert_equal(two[9], 16)
    print("to G6:", two[9], "walks of 9 moves have two causal pasts, none shorter")


def main() raises:
    check_library()
    check_two()
