"""The degree of a random node, level by level (../docs/hardness/complexity.md, section 3).

The degree of the node (w, e) of U(G, r) is read from the length sets D on G,
without building U(G, r):

    deg(w, e) = [e in D(w)] |N[w]|  +  #{u in N[w] : e - 1 in D(u)}

so G7 of 0^w is reached from the stored D on G6 (found lengths only; 9 are
open). The prediction for the current rule is P(deg = 2^(j+1) - 1) = 2^-(j+1).
For the repeated directed edge rule D(u) is every length from the depth of u to
A - depth(u), with A = 2|E| + |V|.

Run from research/: mojo run -I mojo experiments/local_limit.mojo
"""

from unfolding.graph import Graph
from unfolding.store import (
    distances, find_word, history_graph, load, parse_word, search,
)


def two(x: Float64) -> String:
    var t = Int(x * 10000 + 0.5)
    var frac = String(t % 10000)
    while frac.byte_length() < 4:
        var longer = "0" + frac
        frac = longer^
    return String(t // 10000) + "." + frac


def degrees(g: Graph, d: List[List[Bool]], longest: Int, name: String):
    """The degree law of the next graph, from D on this one."""
    var count = List[Int](length=2 * g.size() + 32, fill=0)
    var total = 0
    for w in range(g.size()):
        for e in range(longest + 2):
            var deg = 0
            if e <= longest and d[w][e]:
                deg += len(g.adj[w]) + 1
            if e > 0 and e - 1 <= longest:
                if d[w][e - 1]:
                    deg += 1
                for u in g.adj[w]:
                    if d[u][e - 1]:
                        deg += 1
            if deg > 0:
                count[deg] += 1
                total += 1
    var sum = 0
    var line = name + ": nodes " + String(total)
    for deg in range(len(count)):
        sum += deg * count[deg]
    line += "  mean degree " + two(Float64(sum) / Float64(total))
    var shown = 0
    for t in [1, 3, 7, 15, 31]:
        line += "  P" + String(t) + " " + two(Float64(count[t]) / Float64(total))
        shown += count[t]
    line += "  other " + two(Float64(total - shown) / Float64(total))
    print(line)


def fullness(g: Graph, d: List[List[Bool]], name: String):
    """How close the length sets are to full intervals of equal length."""
    var top = 0
    var lows = List[Int]()
    var highs = List[Int]()
    var gaps = 0
    for v in range(g.size()):
        var low = -1
        var high = -1
        var have = 0
        for x in range(len(d[v])):
            if d[v][x]:
                if low < 0:
                    low = x
                high = x
                have += 1
        if have != (high - low) // 2 + 1:
            gaps += 1
        lows.append(low)
        highs.append(high)
        top = max(top, high)
    var worst = 0
    var near = 0
    var sum = 0
    for v in range(g.size()):
        sum += highs[v]
        worst = max(worst, lows[v])
        if highs[v] * 10 >= top * 9:
            near += 1
    print(
        name, ": longest", top, " mean longest at a node", two(Float64(sum) / Float64(g.size())),
        " nodes within 10% of it", two(Float64(near) / Float64(g.size())),
        " largest shortest", worst, " nodes with gaps", gaps,
    )


def unfold_long(g: Graph, d: List[List[Bool]], longest: Int) -> Graph:
    """U from D, for lengths that may exceed |G|, which unfold_from cuts off."""
    var width = longest + 2
    var id = List[Int](length=g.size() * width, fill=-1)
    var tails = List[Int]()
    var heads = List[Int]()
    var n = 1
    id[0] = 0  # the root is vertex 0, at length 0
    for e in range(longest + 1):
        for u in range(g.size()):
            if not d[u][e]:
                continue
            var near = g.adj[u].copy()
            near.append(u)
            for w in near:
                var key = w * width + e + 1
                if id[key] < 0:
                    id[key] = n
                    n += 1
                tails.append(id[u * width + e])
                heads.append(id[key])
    var out = Graph(n)
    for i in range(len(tails)):
        out.add_edge(tails[i], heads[i])
    return out^


def arcs() raises:
    var g = Graph(1)
    for k in range(1, 5):
        var edges = 0
        for v in range(g.size()):
            edges += len(g.adj[v])
        var a = edges + g.size()
        var depth = distances(g, 0)
        var table = List[List[Bool]]()
        for v in range(g.size()):
            var row = List[Bool](length=a + 1, fill=False)
            for x in range(depth[v], a - depth[v] + 1):
                row[x] = True
            table.append(row^)
        degrees(g, table, a, "directed edge G" + String(k + 1))
        if k < 4:
            g = unfold_long(g, table, a)


def main() raises:
    var roots: List[String] = []
    var word = String("0")
    for k in range(1, 7):
        var h = history_graph("store", roots)
        var r = find_word(h.words, parse_word(word))
        roots.append(word)
        var found = load("store", roots, h.graph, r)
        var lengths = found.value().copy() if found else search(h.graph, r)
        var table = lengths.table()
        fullness(h.graph, table, "0^w D on G" + String(k))
        degrees(h.graph, table, h.graph.size() - 1, "0^w G" + String(k + 1))
        word += ".0"
    arcs()
