"""Causality with no stopping rule (docs/rule/causal.md, "With no stopping rule").

An event is an edge of one graph of a history, from a node to one a row down. It
needs the edge it walks, its shadow, and one event into its tail. Every minimal
set of events with which a walk can be made is found by trying each way of
giving a tail its event, and compared with the birth lines alone: the walk's
steps and all their shadows.

Run from research/ (about a minute):

    mojo run -I mojo experiments/free_causal.mojo
"""

from unfolding.counts import lattice_steps
from unfolding.lattice import distance


def cut(w: List[Int]) -> List[Int]:
    var out = List[Int]()
    for i in range(len(w) - 1):
        out.append(w[i])
    return out^


def present(roots: List[List[Int]], w: List[Int]) -> Bool:
    """w is a node of the history: a word of k depths is in G_(k+1) if its
    prefix is in G_k and its last depth is no less than that node's distance
    from the root `roots[k - 1]`."""
    if not w:
        return True
    var v = cut(w)
    for x in v:
        if x < 0:
            return False
    return present(roots, v) and w[len(w) - 1] >= distance(roots[len(w) - 1], v)


def beside(roots: List[List[Int]], v: List[Int]) -> List[List[Int]]:
    """v and its neighbours."""
    var out = List[List[Int]]()
    for step in lattice_steps(len(v)):
        var w = List[Int]()
        for i in range(len(v)):
            w.append(v[i] + step[i])
        if present(roots, w):
            out.append(w^)
    return out^


def text(w: List[Int]) -> String:
    var out = String()
    for x in w:
        out += String(x) + "."
    return out


@fieldwise_init
struct Edge(Copyable, Movable):
    var tail: List[Int]
    var head: List[Int]

    def key(self) -> String:
        return text(self.tail) + ">" + text(self.head)


struct Events(Copyable, Movable):
    """A set of events of one history."""

    var has: Dict[String, Int]
    var edges: List[Edge]
    var into: Dict[String, Int]
    """How many events of the set make each node."""

    def __init__(out self):
        self.has = Dict[String, Int]()
        self.edges = List[Edge]()
        self.into = Dict[String, Int]()

    def add(mut self, var tail: List[Int], var head: List[Int]):
        """The event, the one it walked, and so on down to a stay."""
        while head and tail != head:
            if tail[len(tail) - 1] > head[len(head) - 1]:
                swap(tail, head)
            var e = Edge(tail.copy(), head.copy())
            var key = e.key()
            if key in self.has:
                return
            self.has[key] = len(self.edges)
            self.edges.append(e^)
            var made = text(head)
            self.into[made] = self.into.get(made, 0) + 1
            tail = cut(tail)
            head = cut(head)

    def unmade(self) -> Int:
        """An event whose tail nothing makes, or -1. A root needs no event."""
        for i in range(len(self.edges)):
            ref t = self.edges[i].tail
            if t[len(t) - 1] > 0 and text(t) not in self.into:
                return i
        return -1

    def name(self) -> String:
        var keys = List[String]()
        for e in self.edges:
            keys.append(e.key())
        sort(keys)
        var out = String()
        for k in keys:
            out += k + " "
        return out


def complete(roots: List[List[Int]], set: Events, mut found: Dict[String, List[String]], mut tried: Dict[String, Bool]) raises:
    var name = set.name()
    if name in tried:
        return
    tried[name] = True
    var i = set.unmade()
    if i < 0:
        var keys = List[String]()
        for e in set.edges:
            keys.append(e.key())
        found[name] = keys^
        return
    var tail = set.edges[i].tail.copy()
    var depth = tail[len(tail) - 1]
    for v in beside(roots, cut(tail)):
        var from_ = v.copy()
        from_.append(depth - 1)
        if present(roots, from_):
            var more = set.copy()
            more.add(from_^, tail.copy())
            complete(roots, more, found, tried)


def minimal(roots: List[List[Int]], set: Events) raises -> Int:
    """How many minimal completions the set has."""
    var found = Dict[String, List[String]]()
    var tried = Dict[String, Bool]()
    complete(roots, set, found, tried)
    var sets = List[List[String]]()
    for entry in found.items():
        sets.append(entry.value.copy())
    var out = 0
    for a in sets:
        var least = True
        for b in sets:
            if len(b) < len(a):
                var inside = True
                for x in b:
                    inside = inside and x in a
                least = least and not inside
        out += Int(least)
    return out


struct Tally(Movable):
    var walks: List[Int]
    var short: List[Int]
    """Walks whose birth lines are not enough, by the graph they end on."""
    var most: List[Int]
    var first: List[String]

    def __init__(out self, levels: Int):
        self.walks = List[Int](length=levels, fill=0)
        self.short = List[Int](length=levels, fill=0)
        self.most = List[Int](length=levels, fill=1)
        self.first = List[String](length=levels, fill=String())


def search(mut roots: List[List[Int]], at: List[Int], events: Events, left: Int, path: String, mut tally: Tally) raises:
    """Every walk of `left` more moves from the node `at`."""
    if left == 0:
        var k = len(at)
        tally.walks[k] += 1
        if events.unmade() >= 0:
            tally.short[k] += 1
            tally.most[k] = max(tally.most[k], minimal(roots, events))
            if not tally.first[k]:
                tally.first[k] = path
        return
    # the jump
    roots.append(at.copy())
    var top = at.copy()
    top.append(0)
    search(roots, top, events, left - 1, path + " [" + text(top) + "]", tally)
    _ = roots.pop()
    if not at:
        return
    var depth = at[len(at) - 1]
    for v in beside(roots, cut(at)):
        var next = v.copy()
        next.append(depth + 1)
        var more = events.copy()
        more.add(at.copy(), next.copy())
        search(roots, next, more, left - 1, path + " " + text(next), tally)


def main() raises:
    var most = 8
    for moves in range(1, most + 1):
        var tally = Tally(moves + 1)
        var roots = List[List[Int]]()
        search(roots, List[Int](), Events(), moves, String(), tally)
        print(moves, "moves", flush=True)
        for k in range(moves + 1):
            if tally.walks[k]:
                print(
                    "   ending on G", k + 1, ": ", tally.walks[k], " walks, ", tally.short[k],
                    " need more than their birth lines, most minimal pasts ", tally.most[k], sep="",
                )
                if tally.first[k] and tally.walks[k]:
                    print("      first:", tally.first[k], flush=True)
