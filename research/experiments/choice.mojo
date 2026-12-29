"""Checks that U(G, r) is the union of the orbits of the functions f with f(v)
equal or next to v, each taken up to its first repeat (../docs/rule/notation.md).

The proof is in lean/Unfolding/Choice.lean (with stays). This enumerates every f
on every connected graph with up to 5 vertices, every root, and on G1..G4 of the
history 0^w, with and without stays, and compares with the library. It also
checks that the loop-closing rule is the same union with each orbit closed up.
Run with `mojo run -I mojo experiments/choice.mojo` from `research/`. Tested with
Mojo 1.3.0.
"""

from unfolding.graph import Graph, Unfolding, unfold, unfold_without_stays


def options(g: Graph, stays: Bool) -> List[List[Int]]:
    """The values f(v) may take."""
    var out = List[List[Int]]()
    for v in range(g.size()):
        var row = g.adj[v].copy()
        if stays:
            row.append(v)
        out.append(row^)
    return out^


def advance(mut pick: List[Int], opts: List[List[Int]]) -> Bool:
    """The next function, counting like an odometer; False after the last."""
    for v in range(len(pick)):
        pick[v] += 1
        if pick[v] < len(opts[v]):
            return True
        pick[v] = 0
    return False


def orbit_arrows(opts: List[List[Int]], r: Int) -> List[Bool]:
    """Entry (d n + u) n + w is True when some f has f^d r = u, f(u) = w and
    no repeat up to time d."""
    var n = len(opts)
    var seen = List[Bool](length=(n + 1) * n * n, fill=False)
    for row in opts:
        if len(row) == 0:
            return seen^  # no f exists at all
    var pick = List[Int](length=n, fill=0)
    while True:
        var used = List[Bool](length=n, fill=False)
        var u = r
        var d = 0
        while not used[u]:
            used[u] = True
            var w = opts[u][pick[u]]
            seen[(d * n + u) * n + w] = True
            u = w
            d += 1
        if not advance(pick, opts):
            return seen^


def library_arrows(n: Int, h: Unfolding) -> List[Bool]:
    var seen = List[Bool](length=(n + 1) * n * n, fill=False)
    for i in range(h.graph.size()):
        for j in h.graph.adj[i]:
            if h.depth[j] == h.depth[i] + 1:
                var a = h.depth[i] * n + h.vertex[i]
                seen[a * n + h.vertex[j]] = True
    return seen^


def same(a: List[Bool], b: List[Bool]) -> Bool:
    for i in range(len(a)):
        if a[i] != b[i]:
            return False
    return True


def check(g: Graph, r: Int) raises:
    var n = g.size()
    var with_stays = unfold(g, r)
    if not same(orbit_arrows(options(g, True), r), library_arrows(n, with_stays)):
        raise Error("orbits differ from U")
    var without = unfold_without_stays(g, r)
    if not same(orbit_arrows(options(g, False), r), library_arrows(n, without)):
        raise Error("orbits differ from U without stays")


def connected(g: Graph) -> Bool:
    var seen = List[Bool](length=g.size(), fill=False)
    var todo = List[Int]()
    todo.append(0)
    seen[0] = True
    var count = 1
    while len(todo) > 0:
        var u = todo.pop()
        for w in g.adj[u]:
            if not seen[w]:
                seen[w] = True
                count += 1
                todo.append(w)
    return count == g.size()


def small_graphs() raises:
    var cases = 0
    for n in range(1, 6):
        var pairs = n * (n - 1) // 2
        for mask in range(1 << pairs):
            var g = Graph(n)
            var bit = 0
            for a in range(n):
                for b in range(a + 1, n):
                    if (mask >> bit) & 1:
                        g.add_edge(a, b)
                    bit += 1
            if connected(g):
                for r in range(n):
                    check(g, r)
                    cases += 1
    print("connected graphs up to 5 vertices:", cases, "rooted cases agree")


def history() raises:
    var g = Graph(1)
    for k in range(1, 5):
        check(g, 0)
        var count = 1
        for row in options(g, True):
            count *= len(row)
        print("G", k, ": ", g.size(), " vertices, ", count, " functions, agree", sep="")
        var h = unfold(g, 0)
        g = h.graph.copy()


def loop_closing() raises:
    """Arrows kept. Each orbit is drawn on (vertex, time), and its last arrow
    goes back to the node of the first visit of the repeated vertex."""
    var succ: List[List[Int]] = [List[Int]()]
    for k in range(1, 5):
        var n = len(succ)
        var opts = List[List[Int]]()
        for v in range(n):
            var row = succ[v].copy()
            row.append(v)
            opts.append(row^)
        var index = List[Int](length=(n + 1) * n, fill=-1)
        var out: List[List[Int]] = [List[Int]()]
        index[0] = 0
        var pick = List[Int](length=n, fill=0)
        while True:
            var first = List[Int](length=n, fill=-1)
            var u = 0
            var d = 0
            var a = 0
            while first[u] < 0:
                first[u] = d
                u = opts[u][pick[u]]
                d += 1
                var key = d * n + u
                if index[key] < 0:
                    index[key] = len(out)
                    out.append(List[Int]())
                var b = index[key]
                if b not in out[a]:
                    out[a].append(b)
                a = b
            var back = index[first[u] * n + u]
            if back not in out[a]:
                out[a].append(back)
            if not advance(pick, opts):
                break
        var arrows = 0
        for row in out:
            arrows += len(row)
        succ = out^
        print("loop-closing G", k + 1, ": ", len(succ), " nodes, ", arrows, " arrows", sep="")


def main() raises:
    small_graphs()
    history()
    loop_closing()
