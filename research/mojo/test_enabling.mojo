"""The minimal enablings of unfolding/causal.mojo against the rule itself, with
none of its causes: remove edges from the graphs of a walk's history, unfold
what is left, and see whether the walk can still be made.

Every walk to G4 is checked against every choice of edges to keep. Random walks
to G5 are checked to need each edge of each set they are given. The smallest
enablings of one step (`smallest`) are the smallest among those of every walk to
G5 that goes down all the way and ends with it.

    mojo run -I mojo mojo/test_enabling.mojo
"""

from std.random import seed
from std.testing import assert_equal, assert_true

from figures.history import Step, next_step
from unfolding.causal import Causal
from unfolding.lazy import walk_within
from unfolding.order import Order
from unfolding.total import list_text


struct Edge(Copyable, Movable):
    var level: Int
    var name: String
    """The labels [x][y], along the birth arrow."""
    var walked: Bool
    """Whether the walk goes along it."""

    def __init__(out self, level: Int, name: String, walked: Bool):
        self.level = level
        self.name = name
        self.walked = walked


def name_of(g: Step, a: Int, b: Int) -> String:
    for k in range(len(g.times[a])):
        if g.times[a][k] != g.times[b][k]:
            if g.times[a][k] > g.times[b][k]:
                return g.label(b) + g.label(a)
            break
    return g.label(a) + g.label(b)


def find(g: Step, label: List[Int]) raises -> Int:
    for v in range(g.size()):
        if g.label(v).replace(" ", "") == list_text(label).replace(" ", ""):
            return v
    return -1


def kept(g: Step, level: Int, edges: List[Edge], keep: List[Bool]) -> Step:
    """The graph with only the edges kept."""
    var out = g.copy()
    out.tail = List[Int]()
    out.head = List[Int]()
    for e in range(len(g.tail)):
        var name = name_of(g, g.tail[e], g.head[e])
        for i in range(len(edges)):
            if keep[i] and edges[i].level == level and edges[i].name == name:
                out.tail.append(g.tail[e])
                out.head.append(g.head[e])
    return out^


struct History(Movable):
    """The graphs of one walk, its roots, and every edge below the last graph."""

    var graphs: List[Step]
    var roots: List[Int]
    var edges: List[Edge]
    """Every edge of G2 to G_(k-1), then those the walk takes in G_k."""

    def __init__(out self, walk: List[List[Int]]) raises:
        self.graphs = [Step()]
        self.roots = List[Int]()
        self.edges = List[Edge]()
        var at = 0
        var steps = List[String]()
        var levels = List[Int]()
        for i in range(1, len(walk)):
            var jump = len(walk[i]) > len(walk[i - 1])
            if jump:
                self.roots.append(at)
                self.graphs.append(next_step(self.graphs[len(self.graphs) - 1], at))
            var g = len(self.graphs) - 1
            var v = find(self.graphs[g], walk[i])
            assert_true(v >= 0)
            if not jump:
                steps.append(name_of(self.graphs[g], at, v))
                levels.append(g + 1)
            at = v
        var top = len(self.graphs)
        for level in range(2, top):
            ref g = self.graphs[level - 1]
            for e in range(len(g.tail)):
                var name = name_of(g, g.tail[e], g.head[e])
                var walked = False
                for i in range(len(steps)):
                    walked = walked or levels[i] == level and steps[i] == name
                self.edges.append(Edge(level, name, walked))
        for i in range(len(steps)):
            if levels[i] == top:
                self.edges.append(Edge(top, steps[i], True))

    def enough(self, keep: List[Bool]) raises -> Bool:
        """Whether unfolding only what is kept still makes every kept edge."""
        for i in range(len(self.edges)):
            if self.edges[i].walked and not keep[i]:
                return False
        for level in range(2, len(self.graphs) + 1):
            # the root keeps its label, so it is found by it
            var from_ = kept(self.graphs[level - 2], level - 1, self.edges, keep)
            var made = next_step(from_, self.roots[level - 2])
            var names = List[String]()
            for e in range(len(made.tail)):
                names.append(name_of(made, made.tail[e], made.head[e]))
            for i in range(len(self.edges)):
                if keep[i] and self.edges[i].level == level and self.edges[i].name not in names:
                    return False
        return True


def library(mut q: Causal, walk: List[List[Int]], h: History) raises -> List[List[Bool]]:
    """The library's minimal enablings, as choices of the history's edges."""
    var taken = q.follow(walk)
    var out = List[List[Bool]]()
    for set in q.enabling(taken, q.makings()):
        var keep = List[Bool](length=len(h.edges), fill=False)
        for f in set:
            ref e = q.events[f]
            if e.jump:
                continue
            var names = q.names(f)
            var found = False
            for i in range(len(h.edges)):
                if h.edges[i].level == e.level and h.edges[i].name == names[0] + names[1]:
                    keep[i] = True
                    found = True
            assert_true(found, "an edge outside the walk's history")
        out.append(keep^)
    return out^


def reached(g: Step, root: Int) -> List[Bool]:
    """The nodes joined to the root."""
    var out = List[Bool](length=g.size(), fill=False)
    out[root] = True
    var changed = True
    while changed:
        changed = False
        for e in range(len(g.tail)):
            if out[g.tail[e]] != out[g.head[e]]:
                out[g.tail[e]] = True
                out[g.head[e]] = True
                changed = True
    return out^


def survivors(h: History, keep: List[Bool]) raises -> List[Bool]:
    """The kept edges that stay when those not made by unfolding what is below,
    or cut off from the root of their graph, are removed, until none is."""
    var left = keep.copy()
    var changed = True
    while changed:
        changed = False
        var root = 0  # of the graph at hand, or -1 once it is cut off
        var joined: List[Bool] = [True]
        for level in range(2, len(h.graphs) + 1):
            var names = List[String]()
            var on = List[String]()
            ref from_ = h.graphs[level - 2]
            if joined[h.roots[level - 2]]:
                var made = next_step(kept(from_, level - 1, h.edges, left), h.roots[level - 2])
                for e in range(len(made.tail)):
                    names.append(name_of(made, made.tail[e], made.head[e]))
            var g = kept(h.graphs[level - 1], level, h.edges, left)
            for v in range(g.size()):
                if g.depth[v] == 0:
                    root = v
            var now = reached(g, root)
            if not joined[h.roots[level - 2]]:
                now = List[Bool](length=g.size(), fill=False)
            for e in range(len(g.tail)):
                if now[g.tail[e]]:
                    on.append(name_of(g, g.tail[e], g.head[e]))
            for i in range(len(h.edges)):
                if left[i] and h.edges[i].level == level:
                    if h.edges[i].name not in names or h.edges[i].name not in on:
                        left[i] = False
                        changed = True
            joined = now^
    return left^


def check_order(mut q: Causal, walk: List[List[Int]], h: History) raises -> Int:
    """Each set's `needs` against the rule: take an edge away and see which go
    with it. Returns the number of pairs."""
    var taken = q.follow(walk)
    var makings = q.makings()
    var pairs = 0
    for set in q.enabling(taken, makings):
        var order = Order(q, set, makings)
        var index = List[Int](length=len(set), fill=-1)  # of each event's edge
        var keep = List[Bool](length=len(h.edges), fill=False)
        for p in range(len(set)):
            ref e = q.events[set[p]]
            if e.jump:
                continue
            var names = q.names(set[p])
            for i in range(len(h.edges)):
                if h.edges[i].level == e.level and h.edges[i].name == names[0] + names[1]:
                    index[p] = i
                    keep[i] = True
        var all_ = survivors(h, keep)
        for x in range(len(set)):
            if index[x] < 0:
                continue
            var less = keep.copy()
            less[index[x]] = False
            var left = survivors(h, less)
            for p in range(len(set)):
                if p != x and index[p] >= 0:
                    assert_true(all_[index[p]])
                    assert_equal(order.needs[p][x], not left[index[p]])
                    pairs += 1
    return pairs


def on_birth_lines(q: Causal, taken: List[Int], h: History, keep: List[Bool]) raises -> Bool:
    """Whether each edge kept is one a step takes, or one crossed to make such."""
    var born = List[String]()
    for t in taken:
        var e = t
        while e >= 0:
            var names = q.names(e)
            born.append(String(q.events[e].level, names[0], names[1]))
            e = q.events[e].walked
    for i in range(len(h.edges)):
        if keep[i] and String(h.edges[i].level, h.edges[i].name) not in born:
            return False
    return True


def brute(h: History) raises -> List[List[Bool]]:
    """Every smallest choice of edges that is enough, by trying them all."""
    var free = List[Int]()
    for i in range(len(h.edges)):
        if not h.edges[i].walked:
            free.append(i)
    var found = List[Int]()
    var out = List[List[Bool]]()
    for mask in range(1 << len(free)):
        var smaller = False
        for f in found:
            smaller = smaller or f & mask == f
        if smaller:
            continue
        var keep = List[Bool](length=len(h.edges), fill=False)
        for i in range(len(h.edges)):
            keep[i] = h.edges[i].walked
        for b in range(len(free)):
            keep[free[b]] = (mask >> b) & 1 == 1
        if h.enough(keep):
            found.append(mask)
            out.append(keep^)
    return out^


def walks(
    mut walk: List[List[Int]], graphs: List[Step], at: Int, seen: List[Int],
    levels: Int, mut out: List[List[List[Int]]],
) raises:
    """Every walk of the rule that stays within G_levels, from `walk` on."""
    ref g = graphs[len(graphs) - 1]
    for e in range(len(g.tail)):
        var v = -1
        if g.tail[e] == at:
            v = g.head[e]
        elif g.head[e] == at:
            v = g.tail[e]
        if v < 0 or v == at or v in seen:
            continue
        walk.append(g.times[v].copy())
        out.append(walk.copy())
        var now = seen.copy()
        now.append(v)
        walks(walk, graphs, v, now, levels, out)
        _ = walk.pop()
    if len(graphs) < levels:
        var more = graphs.copy()
        more.append(next_step(g, at))
        ref top = more[len(more) - 1]
        for v in range(top.size()):
            if top.depth[v] == 0:
                walk.append(top.times[v].copy())
                out.append(walk.copy())
                walks(walk, more, v, [v], levels, out)
                _ = walk.pop()


def same(a: List[Bool], b: List[Bool]) -> Bool:
    for i in range(len(a)):
        if a[i] != b[i]:
            return False
    return True


def down_walks(
    mut walk: List[List[Int]], graphs: List[Step], at: Int, levels: Int,
    mut out: List[List[List[Int]]],
):
    """Every walk that only steps down or jumps, from `walk` on."""
    ref g = graphs[len(graphs) - 1]
    for e in range(len(g.tail)):
        var v = -1
        if g.tail[e] == at and g.depth[g.head[e]] > g.depth[at]:
            v = g.head[e]
        elif g.head[e] == at and g.depth[g.tail[e]] > g.depth[at]:
            v = g.tail[e]
        if v < 0:
            continue
        walk.append(g.times[v].copy())
        out.append(walk.copy())
        down_walks(walk, graphs, v, levels, out)
        _ = walk.pop()
    if len(graphs) < levels:
        var more = graphs.copy()
        more.append(next_step(g, at))
        ref top = more[len(more) - 1]
        for v in range(top.size()):
            if top.depth[v] == 0:
                walk.append(top.times[v].copy())
                out.append(walk.copy())
                down_walks(walk, more, v, levels, out)
                _ = walk.pop()


def check_smallest(levels: Int) raises:
    var walk: List[List[Int]] = [List[Int]()]
    var all_ = List[List[List[Int]]]()
    down_walks(walk, [Step()], 0, levels, all_)
    var q = Causal()
    var taken = List[List[Int]]()
    for w in all_:
        taken.append(q.follow(w))
    var makings = q.makings()
    var smallest = q.smallest()
    var found = List[List[List[Int]]](length=len(q.events), fill=List[List[Int]]())
    for t in taken:
        var last = t[len(t) - 1]
        for set in q.enabling(t, makings):
            found[last].append(set.copy())
    var several = 0
    for e in range(1, len(q.events)):
        if len(found[e]) == 0:
            continue
        var least = List[List[Int]]()
        for a in found[e]:
            var minimal = True
            for b in found[e]:
                minimal = minimal and not (len(b) < len(a) and within(b, a))
            var new = True
            for c in least:
                new = new and not (len(c) == len(a) and within(c, a))
            if minimal and new:
                least.append(a.copy())
        assert_equal(len(least), len(smallest[e]))
        for a in least:
            var there = False
            for b in smallest[e]:
                there = there or len(a) == len(b) and within(a, b)
            assert_true(there)
        several += Int(len(least) > 1)
    print("smallest:", len(all_), "walks going down to G", levels, "give the sets of each step;", several, "steps have more than one")


def within(a: List[Int], b: List[Int]) -> Bool:
    for x in a:
        if x not in b:
            return False
    return True


def box_needs(q: Causal, i: Int, mut memo: Dict[Int, List[List[Int]]]) raises -> List[List[Int]]:
    """The smallest sets of edges below with all a box needs, reading the causal
    graph locally: the edge it walked, and the node it grows from."""
    ref e = q.events[i]
    var out: List[List[Int]] = [List[Int]()]
    if e.jump:
        return out^
    if e.walked >= 0:
        var with_walked = box_needs(q, e.walked, memo)
        for ref set in with_walked:
            if e.walked not in set:
                set.append(e.walked)
        out = with_walked^
    var from_node = node_needs(q, e.graph, e.tail, memo)
    var both = List[List[Int]]()
    for a in out:
        for b in from_node:
            var set = a.copy()
            for f in b:
                if f not in set:
                    set.append(f)
            keep_smallest(both, set)
    return both^


def node_needs(q: Causal, g: Int, v: Int, mut memo: Dict[Int, List[List[Int]]]) raises -> List[List[Int]]:
    """What any one box into the node needs."""
    var key = g * len(q.events) + v
    if key not in memo:
        var found = List[List[Int]]()
        for f in q.made[g][v]:
            for set in box_needs(q, f, memo):
                keep_smallest(found, set)
        memo[key] = found^
    return memo[key].copy()


def keep_smallest(mut sets: List[List[Int]], new: List[Int]):
    var out = List[List[Int]]()
    for old in sets:
        if within(old, new):
            return
        if not within(new, old):
            out.append(old.copy())
    out.append(new.copy())
    sets = out^


def check_local(levels: Int) raises:
    """Whether "a box needs every arrow into it, a circle any one" says the same
    as the walks, in each history."""
    var q = Causal()
    q.every(levels)
    var makings = q.makings()
    var memo = Dict[Int, List[List[Int]]]()
    var edges = List[Int](length=levels + 1, fill=0)
    var same_ = List[Int](length=levels + 1, fill=0)
    for i in range(1, len(q.events)):
        if q.events[i].jump:
            continue
        var local = box_needs(q, i, memo)
        var equal = len(local) == len(makings[i])
        for a in local:
            var there = False
            for b in makings[i]:
                there = there or len(a) == len(b) and within(a, b)
            equal = equal and there
        # it never misses a real way: each holds one that is allowed
        for b in makings[i]:
            var covered = False
            for a in local:
                covered = covered or within(a, b)
            assert_true(covered)
        edges[q.events[i].level] += 1
        same_[q.events[i].level] += Int(equal)
    for level in range(2, levels):
        assert_equal(same_[level], edges[level])
    assert_equal(edges[levels], 7690)
    assert_equal(same_[levels], 4866)
    print("local reading: as the walks for every edge to G", levels - 1, "; in G", levels, "for", same_[levels], "of", edges[levels])


def main() raises:
    var walk: List[List[Int]] = [List[Int]()]
    var all_ = List[List[List[Int]]]()
    walks(walk, [Step()], 0, [0], 4, all_)
    var q = Causal()
    var most = 0
    for w in all_:
        var h = History(w)
        var truth = brute(h)
        var given = library(q, w, h)
        assert_equal(len(given), len(truth))
        for a in given:
            var found = False
            for b in truth:
                found = found or same(a, b)
            assert_true(found, "a set the brute force does not find")
        most = max(most, len(truth))
        for set in given:
            assert_true(on_birth_lines(q, q.follow(w), h, set), "an edge off every birth line")
    print("enabling:", len(all_), "walks to G4, each as by trying every set of edges, and on its birth lines; most sets", most)

    var pairs = 0
    for w in all_:
        var h = History(w)
        pairs += check_order(q, w, h)
    for n in range(100):
        seed(n)
        var w = walk_within(5)
        var h = History(w)
        var fresh = Causal()
        pairs += check_order(fresh, w, h)
    print("order:", pairs, "pairs of edges, needed exactly when the rule loses one without the other")

    var sampled = 100
    var several = 0
    var off = 0
    for n in range(sampled):
        seed(n)
        var w = walk_within(5)
        var h = History(w)
        var given = library(q, w, h)
        several += Int(len(given) > 1)
        off += Int(not on_birth_lines(q, q.follow(w), h, given[0]))
        for keep in given:
            assert_true(h.enough(keep), "not enough")
            for i in range(len(h.edges)):
                if keep[i]:
                    var less = keep.copy()
                    less[i] = False
                    assert_true(not h.enough(less), "an edge it can do without")
    print("enabling:", sampled, "random walks to G5, every set enough and with nothing to spare;", several, "have more than one,", off, "leave the birth lines")
    # a walk with two: either way round a loop of G4 makes its last edge
    seed(18758)
    var w = walk_within(5)
    var h = History(w)
    var given = library(q, w, h)
    assert_equal(len(given), 2)
    var two = Causal()
    _ = check_order(two, w, h)
    for keep in given:
        assert_true(h.enough(keep))
        for i in range(len(h.edges)):
            if keep[i]:
                var less = keep.copy()
                less[i] = False
                assert_true(not h.enough(less))
    print("enabling: walk 18758 has two, each enough and with nothing to spare")
    check_smallest(5)
    check_local(5)
