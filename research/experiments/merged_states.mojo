"""How many states has the merged-state path search on parts of G6 of 0^w?

    mojo run -I mojo experiments/merged_states.mojo [CAP] [SIZE...]   (from research/)

A state is (end of the path, unvisited vertices still reachable); walks in the
same state have the same continuations, so their lengths are merged
(docs/rule/structure.md). Of two twins only the lower unvisited one is tried. The
part H_m is induced on the first m vertices of G6, in order of depth, and the
search runs on the largest block of H_m: the rest of D follows from blocks
(mojo/unfolding/lengths.mojo). CAP stops a run after that many states
(default 20 million, under 4 GB).
"""

from std.bit import count_trailing_zeros, pop_count
from std.sys import argv
from std.time import perf_counter_ns

from unfolding.graph import Graph, path_lengths, unfold
from unfolding.lengths import blocks


comptime WORDS = 4
comptime MOST = 64 * WORDS
comptime Bits = SIMD[DType.uint64, WORDS]


@always_inline
def bit(v: Int) -> Bits:
    var out = Bits(0)
    out[v >> 6] = UInt64(1) << UInt64(v & 63)
    return out


@always_inline
def size_of(x: Bits) -> Int:
    return Int(pop_count(x).reduce_add())


def members(x: Bits) -> List[Int]:
    var out = List[Int]()
    for i in range(WORDS):
        var word = x[i]
        while word != 0:
            out.append(64 * i + Int(count_trailing_zeros(word)))
            word &= word - 1
    return out^


def reach(adj: List[Bits], v: Int, free: Bits) -> Bits:
    var seen = Bits(0)
    var front = adj[v] & free
    while any(front.ne(0)):
        seen |= front
        var next = Bits(0)
        for i in range(WORDS):
            var word = front[i]
            while word != 0:
                next |= adj[64 * i + Int(count_trailing_zeros(word))]
                word &= word - 1
        front = next & free & ~seen
    return seen


@fieldwise_init
struct Key(Copyable, Equatable, Hashable, ImplicitlyCopyable, Movable):
    var region: Bits
    var end: Int

    def __eq__(self, other: Self) -> Bool:
        return self.end == other.end and all(self.region.eq(other.region))


@fieldwise_init
struct Count(Movable):
    var states: Int
    var done: Bool
    var lengths: List[Bits]
    """D(v), for comparison with plain enumeration. Incomplete unless done."""


def count_states(g: Graph, root: Int, cap: Int) raises -> Count:
    var n = g.size()
    var adj = List[Bits]()
    for v in range(n):
        var row = Bits(0)
        for w in g.adj[v]:
            row |= bit(w)
        adj.append(row)
    # lower[w]: the twins of w with smaller numbers, to be visited before it.
    var lower = List[Bits](length=n, fill=Bits(0))
    for w in range(n):
        for u in range(w):
            if u != root and all(adj[u].eq(adj[w])):
                lower[w] |= bit(u)

    var free = Bits(0)
    for v in range(n):
        if v != root:
            free |= bit(v)

    # Regions only shrink, so states are taken by region size, largest first,
    # and each size is forgotten once expanded.
    var layers = List[Dict[Key, Bits]]()
    for _ in range(n + 1):
        layers.append(Dict[Key, Bits]())
    var start = reach(adj, root, free)
    layers[size_of(start)][Key(start, root)] = bit(0)

    var result = List[Bits](length=n, fill=Bits(0))
    var total = 1
    for _ in range(n + 1):
        var layer = layers.pop()
        for entry in layer.items():
            var v = entry.key.end
            var region = entry.key.region
            var lengths = entry.value
            result[v] |= lengths
            var longer = lengths << 1
            for i in range(WORDS - 1, 0, -1):
                longer[i] |= lengths[i - 1] >> 63
            for w in members(adj[v] & region):
                if any((lower[w] & region).ne(0)):
                    continue
                var rest = reach(adj, w, region & ~bit(w))
                var key = Key(rest, w)
                ref into = layers[size_of(rest)]
                var old = into.get(key)
                if old:
                    into[key.copy()] = old.value() | longer
                else:
                    into[key^] = longer
                    total += 1
                    if total >= cap:
                        return Count(total, False, result^)
    return Count(total, True, result^)


def origin_graph() raises -> Graph:
    """G6 of 0^w. Its origin, the next root, is vertex 0."""
    var g = Graph(1)
    for _ in range(5):
        g = unfold(g, 0).graph.copy()
    return g^


def largest_block(g: Graph, m: Int) -> Tuple[Graph, Int]:
    """The largest block of H_m, and the vertex where paths enter it."""
    var part = Graph(m)
    for v in range(m):
        for w in g.adj[v]:
            if v < w and w < m:
                part.add_edge(v, w)
    var all = blocks(part, 0)
    var best = 0
    for i in range(len(all)):
        if len(all[i].vertices) > len(all[best].vertices):
            best = i
    var keep = all[best].vertices.copy()
    sort(keep)
    var local = List[Int](length=m, fill=-1)
    for i in range(len(keep)):
        local[keep[i]] = i
    var sub = Graph(len(keep))
    for e in all[best].edges:
        sub.add_edge(local[e[0]], local[e[1]])
    return (sub^, local[all[best].vertices[0]])


def sorted_near(g: Graph, v: Int) -> List[Int]:
    var out = g.adj[v].copy()
    sort(out)
    return out^


def check(g: Graph, root: Int, got: Count) raises:
    var plain = path_lengths(g, root)
    for v in range(g.size()):
        # Twins share their lengths, and only the lower ones are tried first.
        var shared = got.lengths[v]
        for u in range(g.size()):
            if u != root and v != root and sorted_near(g, u) == sorted_near(g, v):
                shared |= got.lengths[u]
        for d in range(g.size()):
            if plain[v][d] != any((shared & bit(d)).ne(0)):
                raise Error("merged search disagrees with enumeration")


def main() raises:
    var args = argv()
    var cap = Int(String(args[1])) if len(args) > 1 else 20_000_000
    var sizes = List[Int]()
    for i in range(2, len(args)):
        sizes.append(Int(String(args[i])))
    if len(sizes) == 0:
        sizes = [30, 40, 50, 59, 70, 80, 90, 100, 110, 120]
    var g = origin_graph()
    print("m", "block", "edges", "states", "seconds", "", sep="\t")
    for m in sizes:
        var part = largest_block(g, m)
        ref h = part[0]
        if h.size() > MOST:
            raise Error("block too large for " + String(MOST) + " bits")
        var edges = 0
        for v in range(h.size()):
            edges += len(h.adj[v])
        var t = perf_counter_ns()
        var got = count_states(h, part[1], cap)
        var seconds = Float64(perf_counter_ns() - t) / 1e9
        var note = String("") if got.done else String("stopped at the cap")
        if got.done and h.size() <= 45:
            check(h, part[1], got)
            note = "agrees with enumeration"
        print(m, h.size(), edges // 2, got.states, Float64(Int(seconds * 10)) / 10.0, note, sep="\t")
        if not got.done:
            break
