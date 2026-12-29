"""Where the birth lines of a walk are its causal past (docs/rule/causal.md,
"Minimal enablings").

The minimal enablings are found by closing the walk's edges under what each
needs: the edge it walked, and a path to its base as long as its depth. Where no
such path is among the edges kept, every path of the graph before is tried. The
first round, with no path added, is the birth lines.

Every walk to G5 has the birth lines as its one minimal enabling. To G6 the
shortest walk that needs more has 8 moves, and the shortest with two minimal
enablings has 10.

    mojo run -I mojo mojo/check_birth_lines.mojo
"""

from std.testing import assert_equal

from unfolding.history import Step, next_step, every_walk
from unfolding.lazy import Walker
from unfolding.total import list_text


def edge_key(k: Int, a: Int, b: Int) -> Int:
    """The edge a, b of graph k (G_(k+1)), either way round."""
    return (k << 40) + (min(a, b) << 20) + max(a, b)


struct History(Movable):
    """The graphs of one walk, with its own steps."""

    var graphs: List[Step]
    var near: List[List[List[Int]]]
    var root: List[Int]
    """`root[k]`: the node of graph k that graph k + 1 was unfolded about."""
    var own: List[Int]
    """The edges the walk steps along."""

    def __init__(out self, walk: List[List[Int]]) raises:
        self.graphs = [Step()]
        self.near = [[List[Int]()]]
        self.root = List[Int]()
        self.own = List[Int]()
        var at = 0
        for i in range(1, len(walk)):
            var jump = len(walk[i]) > len(walk[i - 1])
            if jump:
                self.root.append(at)
                var g = next_step(self.graphs[len(self.graphs) - 1], at)
                var near = List[List[Int]](length=g.size(), fill=List[Int]())
                for e in range(len(g.tail)):
                    near[g.tail[e]].append(g.head[e])
                    near[g.head[e]].append(g.tail[e])
                self.graphs.append(g^)
                self.near.append(near^)
            var k = len(self.graphs) - 1
            var v = self.graphs[k].node(walk[i])
            if not jump:
                self.own.append(edge_key(k, at, v))
            at = v


struct Kept(Copyable, Movable):
    """A choice of edges, in the order they were taken."""

    var has: Dict[Int, Bool]
    var order: List[Int]

    def __init__(out self):
        self.has = Dict[Int, Bool]()
        self.order = List[Int]()

    def add(mut self, h: History, k: Int, a: Int, b: Int) raises:
        """An edge, the edge it walked, and so on down to a stay."""
        var e = edge_key(k, a, b)
        if e in self.has:
            return
        self.has[e] = True
        self.order.append(e)
        var x = h.graphs[k].column[a]
        var y = h.graphs[k].column[b]
        if x != y:
            self.add(h, k - 1, x, y)


def paths(
    h: History, k: Int, at: Int, target: Int, left: Int, mut used: List[Int],
    mut out: List[List[Int]], within: Kept, any_edge: Bool,
) raises:
    """The paths of `left` steps in graph k, along every edge or only those kept."""
    if left == 0:
        if at == target:
            var p = used.copy()
            p.append(at)
            out.append(p^)
        return
    if at == target:
        return
    used.append(at)
    for w in h.near[k][at]:
        if w not in used and (any_edge or edge_key(k, at, w) in within.has):
            paths(h, k, w, target, left - 1, used, out, within, any_edge)
    _ = used.pop()


def close(
    h: History, kept: Kept, mut out: List[List[Int]], mut seen: Dict[String, Bool],
) raises:
    """Every way of adding edges until each edge kept has its path."""
    for e in kept.order:
        var k = e >> 40
        if k < 2:
            continue  # G1 is one vertex
        ref g = h.graphs[k]
        var a = (e >> 20) & 0xFFFFF
        var b = e & 0xFFFFF
        var top = a if g.depth[a] < g.depth[b] else b
        var used = List[Int]()
        var found = List[List[Int]]()
        paths(h, k - 1, h.root[k - 1], g.column[top], g.depth[top], used, found, kept, False)
        if found:
            continue
        paths(h, k - 1, h.root[k - 1], g.column[top], g.depth[top], used, found, kept, True)
        for p in found:
            var more = kept.copy()
            for i in range(len(p) - 1):
                more.add(h, k - 1, p[i], p[i + 1])
            close(h, more, out, seen)
        return
    var done = kept.order.copy()
    sort(done)
    var name = String("")
    for e in done:
        name += String(e, ",")
    if name not in seen:
        seen[name] = True
        out.append(done^)


def subset(a: List[Int], b: List[Int]) -> Bool:
    for x in a:
        if x not in b:
            return False
    return True


struct Pasts(Movable):
    var sets: Int
    """How many minimal enablings the walk has."""
    var extra: Bool
    """Whether the first needs an edge off the birth lines."""

    def __init__(out self, walk: List[List[Int]]) raises:
        var h = History(walk)
        var kept = Kept()
        for e in h.own:
            kept.add(h, e >> 40, (e >> 20) & 0xFFFFF, e & 0xFFFFF)
        var found = List[List[Int]]()
        var seen = Dict[String, Bool]()
        close(h, kept, found, seen)
        self.sets = 0
        self.extra = False
        for a in found:
            var least = True
            for b in found:
                if len(b) < len(a) and subset(b, a):
                    least = False
            if least:
                self.sets += 1
                self.extra = self.extra or len(a) > len(kept.order)


@fieldwise_init
struct Count(Copyable, Movable):
    var walks: Int
    var extra: Int
    var several: Int


def search(
    walker: Walker, mut walk: List[List[Int]], left: Int, levels: Int,
    mut count: Count,
) raises:
    """Every walk of `left` more moves on no graph past G_levels."""
    if left == 0:
        var pasts = Pasts(walk)
        count.walks += 1
        count.extra += Int(pasts.extra)
        count.several += Int(pasts.sets > 1)
        return
    var here = walker.copy()
    var open = here.moves()
    var jump = len(here.label()) < levels - 1
    for i in range(len(open) + Int(jump)):
        var next = here.copy()
        next.take(open, i)
        walk.append(next.label())
        search(next, walk, left - 1, levels, count)
        _ = walk.pop()


def main() raises:
    var all_ = every_walk(5)
    for w in all_:
        var pasts = Pasts(w)
        assert_equal(pasts.sets, 1)
        assert_equal(pasts.extra, False)
    print("to G5: all", len(all_), "walks have the birth lines as their one minimal enabling")

    for moves in range(1, 11):
        var count = Count(0, 0, 0)
        var walk: List[List[Int]] = [List[Int]()]
        search(Walker(), walk, moves, 6, count)
        print(
            "to G6,", moves, "moves:", count.walks, "walks,", count.extra,
            "need more than the birth lines,", count.several, "have several pasts",
            flush=True,
        )
        assert_equal(count.extra > 0, moves >= 8)
        assert_equal(count.several > 0, moves >= 10)
