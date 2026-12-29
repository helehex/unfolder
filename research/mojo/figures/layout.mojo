"""Where the nodes of one graph go. Nothing here draws.

An order places each node at (column of the vertex it lies over, depth). The
spring layout has no columns. Both return positions starting at (0, 0).
"""

from std.math import sqrt, cos, sin

from unfolding.history import Step

comptime ORDERS = "colex, lex, span, spring"


@fieldwise_init
struct Positions(Movable):
    var x: List[Float64]
    var y: List[Float64]
    var width: Float64
    var height: Float64


def _lex_before(a: List[Int], b: List[Int]) -> Bool:
    """The words without their last letter, which is the node's depth."""
    for i in range(len(a) - 1):
        if a[i] != b[i]:
            return a[i] < b[i]
    return False


def lex_order(g: Step) -> List[Int]:
    """rank[c]: where column c goes when columns are in lexicographic order."""
    var w = g.width()
    var node = List[Int](length=w, fill=0)
    for v in range(g.size()):
        node[g.column[v]] = v
    var rank = List[Int](length=w, fill=0)
    for c in range(w):
        for other in range(w):
            if _lex_before(g.words[node[other]], g.words[node[c]]):
                rank[c] += 1
    return rank^


def span(g: Step, rank: List[Int]) -> Int:
    """Total horizontal length of the edges, in columns."""
    var total = 0
    for e in range(len(g.tail)):
        total += abs(rank[g.column[g.tail[e]]] - rank[g.column[g.head[e]]])
    return total


def span_order(g: Step) -> List[Int]:
    """Starts from colex and moves one column at a time while that shortens the
    edges. A local minimum: it depends on the search, so it is not canonical."""
    var w = g.width()
    var order = List[Int]()
    for c in range(w):
        order.append(c)
    var rank = order.copy()
    var best = span(g, rank)
    var improved = True
    while improved:
        improved = False
        for i in range(w):
            for j in range(w):
                if i == j:
                    continue
                var moved = order.copy()
                var c = moved.pop(i)
                moved.insert(j, c)
                var trial = List[Int](length=w, fill=0)
                for k in range(w):
                    trial[moved[k]] = k
                var s = span(g, trial)
                if s < best:
                    best = s
                    order = moved^
                    rank = trial^
                    improved = True
    return rank^


def columns(g: Step, rank: List[Int], dx: Float64, dy: Float64) -> Positions:
    var x = List[Float64]()
    var y = List[Float64]()
    for v in range(g.size()):
        x.append(dx * Float64(rank[g.column[v]]))
        y.append(dy * Float64(g.depth[v]))
    return Positions(x^, y^, dx * Float64(g.width() - 1), dy * Float64(g.height() - 1))


def max_span(g: Step, rank: List[Int]) -> Int:
    """The most columns any edge crosses."""
    var most = 0
    for e in range(len(g.tail)):
        most = max(most, abs(rank[g.column[g.tail[e]]] - rank[g.column[g.head[e]]]))
    return most


def row_height(span: Int, dx: Float64, clear: Float64) -> Float64:
    """The least row height at which no edge passes within `clear` of a node it
    does not join.

    Every edge joins neighbouring depths, so only the other nodes of its two
    rows can be near it, and the nearest is one column (dx) from an end. An edge
    over s columns passes that node at distance dx h / sqrt(s^2 dx^2 + h^2),
    which is at least `clear` when h >= clear s dx / sqrt(dx^2 - clear^2).
    """
    return clear * Float64(span) * dx / sqrt(dx * dx - clear * clear)


def grazes(g: Step, p: Positions, clear: Float64) -> Int:
    """The number of (edge, node) pairs closer than `clear` though not joined."""
    var total = 0
    for e in range(len(g.tail)):
        var a = g.tail[e]
        var b = g.head[e]
        var ex = p.x[b] - p.x[a]
        var ey = p.y[b] - p.y[a]
        for v in range(g.size()):
            if v == a or v == b:
                continue
            var t = ((p.x[v] - p.x[a]) * ex + (p.y[v] - p.y[a]) * ey) / (ex * ex + ey * ey)
            t = max(0.0, min(1.0, t))
            var ux = p.x[a] + t * ex - p.x[v]
            var uy = p.y[a] + t * ey - p.y[v]
            if ux * ux + uy * uy < clear * clear - 0.001:
                total += 1
    return total


def spring(g: Step, length: Float64, apart: Float64, rounds: Int = 600) -> Positions:
    """Fruchterman-Reingold from a fixed start, so a graph always lands the same way."""
    var n = g.size()
    var x = List[Float64]()
    var y = List[Float64]()
    var side = length * sqrt(Float64(n))
    for v in range(n):
        # Deeper nodes start further down, to untangle the root from the rest.
        var a = 2.399963 * Float64(v)
        x.append(side / 3 * cos(a) * sqrt(Float64(v + 1) / Float64(n)))
        y.append(Float64(g.depth[v]) * length + 0.1 * length * sin(a))
    for round in range(rounds):
        var heat = side / 8 * (1.0 - Float64(round) / Float64(rounds))
        var fx = List[Float64](length=n, fill=0.0)
        var fy = List[Float64](length=n, fill=0.0)
        for a in range(n):
            for b in range(a + 1, n):
                var ux = x[a] - x[b]
                var uy = y[a] - y[b]
                var d2 = max(ux * ux + uy * uy, 0.01)
                var push = length * length / d2
                fx[a] += ux * push
                fy[a] += uy * push
                fx[b] -= ux * push
                fy[b] -= uy * push
        for e in range(len(g.tail)):
            var a = g.tail[e]
            var b = g.head[e]
            var ux = x[a] - x[b]
            var uy = y[a] - y[b]
            var pull = sqrt(ux * ux + uy * uy) / length
            fx[a] -= ux * pull
            fy[a] -= uy * pull
            fx[b] += ux * pull
            fy[b] += uy * pull
        for v in range(n):
            var f = sqrt(fx[v] * fx[v] + fy[v] * fy[v])
            if f > 0:
                var step = min(f, heat)
                x[v] += fx[v] / f * step
                y[v] += fy[v] / f * step
    # Twins sit almost on top of each other; push them `apart`.
    for _ in range(100):
        for a in range(n):
            for b in range(a + 1, n):
                var ux = x[b] - x[a]
                var uy = y[b] - y[a]
                var d = sqrt(ux * ux + uy * uy)
                if d < apart:
                    if d < 0.01:
                        ux = 1.0
                        uy = 0.0
                        d = 1.0
                    var move = (apart - d) / 2
                    x[a] -= ux / d * move
                    y[a] -= uy / d * move
                    x[b] += ux / d * move
                    y[b] += uy / d * move
    var x0 = x[0]
    var y0 = y[0]
    var x1 = x[0]
    var y1 = y[0]
    for v in range(n):
        x0 = min(x0, x[v])
        y0 = min(y0, y[v])
        x1 = max(x1, x[v])
        y1 = max(y1, y[v])
    for v in range(n):
        x[v] -= x0
        y[v] -= y0
    return Positions(x^, y^, x1 - x0, y1 - y0)
