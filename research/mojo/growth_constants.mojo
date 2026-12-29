"""The computed inputs of docs/growth/growth-constant.md: the bounds on the growth
constant c = lim log2 |G_k| / 2^k of a history.

    mojo run -I mojo mojo/growth_constants.mojo            # from research/
    mojo run -I mojo mojo/growth_constants.mojo --no-stay  # adds the rule without stays

An upper bound is log2(|G_k| + 1) / 2^k for any k, since a step at most
squares the size. A lower bound comes from a lattice L(M, H) inside G_k,
grown by the squaring lemma that check_squaring.mojo checks.
"""

from std.math import log2
from std.sys import argv

from unfolding.graph import Graph, unfold, unfold_from, unfold_without_stays
from unfolding.lengths import blocks
from unfolding.store import distances, find_word, parse_word, word_text
from unfolding.witness import Search


# --- histories ---------------------------------------------------------------


struct History(Copyable, Movable):
    var g: Graph
    var words: List[List[Int]]
    var roots: String

    def __init__(out self):
        """G1, one vertex, whose word is 0."""
        self.g = Graph(1)
        var word: List[Int] = [0]
        self.words = [word^]
        self.roots = ""

    def __init__(out self, var g: Graph, var words: List[List[Int]], roots: String):
        self.g = g^
        self.words = words^
        self.roots = roots

    def step(self, r: Int) -> Self:
        var u = unfold(self.g, r)
        var words = List[List[Int]]()
        for i in range(u.graph.size()):
            var word = self.words[u.vertex[i]].copy()
            word.append(u.depth[i])
            words.append(word^)
        return Self(u.graph.copy(), words^, self.roots + " " + word_text(self.words[r]))


def scan(steps: Int) -> None:
    """The smallest and largest G_k over every history, up to G_steps."""
    var level = List[History]()
    level.append(History())
    for k in range(2, steps + 1):
        var next = List[History]()
        var least = 1 << 60
        var most = 0
        var low = String()
        var high = String()
        var count = 0
        for i in range(len(level)):
            for r in range(level[i].g.size()):
                var h = level[i].step(r)
                var n = h.g.size()
                count += 1
                if n < least:
                    least = n
                    low = h.roots
                if n > most:
                    most = n
                    high = h.roots
                if k < steps:
                    next.append(h^)
        print("G", k, ":", count, "histories; nodes from", least, "(roots", low, ") to", most, "(roots", high, ")")
        level = next^


# --- upper bounds ------------------------------------------------------------


def longest_at_most(g: Graph, r: Int) -> List[Int]:
    """An upper bound on the longest path from r to each vertex: a path crosses
    the blocks in order, and inside one it alternates between the two colours."""
    var n = g.size()
    var colour = distances(g, 0)
    var top = List[Int](length=n, fill=0)
    for block in blocks(g, r):
        var entry = block.vertices[0]
        var count = List[Int](length=2, fill=0)
        for v in block.vertices:
            count[colour[v] & 1] += 1
        var mine = count[colour[entry] & 1]
        var other = len(block.vertices) - mine
        for i in range(1, len(block.vertices)):
            var v = block.vertices[i]
            if (colour[v] - colour[entry]) % 2 == 0:
                top[v] = top[entry] + 2 * min(mine - 1, other)
            else:
                top[v] = top[entry] + 2 * min(mine, other) - 1
    return top^


def nodes_at_most(g: Graph, r: Int) -> Int:
    """An upper bound on |U(G, r)|."""
    var top = longest_at_most(g, r)
    var dist = distances(g, r)
    var total = 1
    for x in range(g.size()):
        var low = dist[x]
        var high = top[x]
        for u in g.adj[x]:
            low = min(low, dist[u])
            high = max(high, top[u])
        total += high - low + 1
    return total


def check_bound() raises:
    """Checks nodes_at_most against the true size, on every step up to U(G5, r)."""
    var level = List[History]()
    level.append(History())
    var checked = 0
    for _ in range(5):
        var next = List[History]()
        for i in range(len(level)):
            for r in range(level[i].g.size()):
                var bound = nodes_at_most(level[i].g, r)
                var h = level[i].step(r)
                if h.g.size() > bound:
                    raise Error("the size bound fails at" + h.roots)
                checked += 1
                next.append(h^)
        level = next^
    print("size bound holds on all", checked, "steps up to G6")


def graph_at_most(g: Graph, r: Int) -> Graph:
    """A graph that contains U(G, r): every length up to the bound."""
    var n = g.size()
    var top = longest_at_most(g, r)
    var dist = distances(g, r)
    var lengths = List[List[Bool]]()
    for v in range(n):
        var row = List[Bool](length=n, fill=False)
        for d in range(dist[v], min(top[v], n - 1) + 1, 2):
            row[d] = True
        lengths.append(row^)
    return unfold_from(g, r, lengths).graph.copy()


def small_history() raises:
    var h = History()
    for root in ["0", "0.0", "0.0.1", "0.0.0.1", "0.1.1.2.2"]:
        h = h.step(find_word(h.words, parse_word(root)))
    var r6 = find_word(h.words, parse_word("0.0.1.1.2.6"))
    var seven = nodes_at_most(h.g, r6)
    print("roots", h.roots, "0.0.1.1.2.6: |G7| <=", seven)
    print("  c <=", log2(Float64(seven + 1)) / 128)
    # Node 0 of G7 is its origin.
    var g7 = graph_at_most(h.g, r6)
    var eight = nodes_at_most(g7, 0)
    print("  then the origin: |G8| <=", eight, " c <=", log2(Float64(eight + 1)) / 256)


# --- lower bounds ------------------------------------------------------------


def lower_constant(var k: Int, var M: Int, var H: Int) -> Float64:
    """A bound c >= this, when G_k contains L(M, H) with M >= 64, H >= 32.

    Grows the lattice by the lemma until the losses no longer show, then
    |G_k| >= M H / 2 gives log2(M H / 4) / 2^k."""
    while M < 1000000 and H < 1000000:
        M -= M % 4
        H -= H % 2
        var next_M = (M - 52) * (H - 17) // 2
        var next_H = (M - 28) * (H - 7) // 2 - M - 3 * H - 16
        M = next_M
        H = next_H
        k += 1
    # With both sides past 10^6 the later steps lose less than 0.01 in all.
    return (log2(Float64(M)) + log2(Float64(H)) - 2 - 0.01) / Float64(1 << k)


def check_lattice(g: Graph, path: List[Int], low: List[Int], high: List[Int]) raises -> Tuple[Int, Int]:
    """(M, H) of the lattice that Lemma 0 builds over `path`, when vertex v has
    every length of its parity from low[v] to high[v]."""
    var seen = List[Bool](length=g.size(), fill=False)
    var bottom = 0
    var top = 1 << 60
    for i in range(len(path)):
        var v = path[i]
        if seen[v]:
            raise Error("not a path: a vertex twice")
        if i > 0 and not g.has_edge(path[i - 1], v):
            raise Error("not a path: no edge")
        seen[v] = True
        bottom = max(bottom, low[v])
        top = min(top, high[v])
    return (len(path) - 1, top - bottom - 1)


def origin_history() raises:
    var h = History()
    for _ in range(5):
        h = h.step(0)
    var ids = Dict[String, Int]()
    for i in range(h.g.size()):
        ids[word_text(h.words[i])] = i
    var n = h.g.size()
    var low = distances(h.g, 0)
    var high = List[Int](length=n, fill=0)
    with open("lengths/g6-stationary.txt", "r") as f:
        for line in f.read().split("\n"):
            if line.byte_length() == 0 or line.startswith("#"):
                continue
            var item = line.split(" ")
            high[ids[String(item[0])]] = Int(String(item[1]))
    var path = List[Int]()
    with open("witnesses/g6-stationary-493.txt", "r") as f:
        for line in f.read().split("\n"):
            var word = String(line.strip())
            if word.byte_length() > 0 and not word.startswith("#") and word != "0.0.0.0.0.0":
                path.append(ids[word])
    var size = check_lattice(h.g, path, low, high)
    print("always-origin history: G7 contains L(", size[0], ",", size[1], ")")
    print("  c >=", lower_constant(7, size[0], size[1]))
    print("  c <=", log2(Float64(566198 + 1)) / 128, "from |G7| <= 566198")


# --- without stays -----------------------------------------------------------


def search_from(g: Graph, r: Int, rounds: Int) raises -> Search:
    var dist = distances(g, r)
    var s = Search(g.copy(), r, 1)
    for round in range(rounds):
        s.run(300000, 4 + round % 3 * 6, 200, True)
        if round % 4 == 3:
            s.restart(r)
            s.walk(r, dist, 1000000, 1)
    return s^


def no_stay() raises:
    """G'8 of the history without stays from the origin, one edge being G'1."""
    var g = Graph(2)
    g.add_edge(0, 1)
    for _ in range(5):
        g = unfold_without_stays(g, 0).graph.copy()
    var n = g.size()
    var six = search_from(g, 0, 40)
    # G'7 from the lengths found: a subgraph of the true one.
    var id = List[Int](length=(n + 1) * n, fill=-1)
    var used = List[Bool](length=(n + 1) * n, fill=False)
    used[0] = True
    for u in range(n):
        for d in range(n):
            if six.found.has(u, d):
                for w in g.adj[u]:
                    used[(d + 1) * n + w] = True
    var count = 0
    for i in range((n + 1) * n):
        if used[i]:
            id[i] = count
            count += 1
    var h = Graph(count)
    for u in range(n):
        for d in range(n):
            if six.found.has(u, d):
                for w in g.adj[u]:
                    h.add_edge(id[d * n + u], id[(d + 1) * n + w])
    print("no stays: |G'6| =", n, " |G'7| >=", count)

    var seven = search_from(h, 0, 200)
    var dist = distances(h, 0)
    var best = 0
    var found_M = 0
    var found_H = 0
    for top in [2400, 2600, 2800, 3000]:
        for bottom in [200, 400, 600]:
            # Vertices with every length of their parity from bottom to top.
            var good = List[Int](length=count, fill=-1)
            var members = List[Int]()
            for v in range(count):
                var d = bottom + (bottom - dist[v]) % 2
                while d <= top and seven.found.has(v, d):
                    d += 2
                if d > top:
                    good[v] = len(members)
                    members.append(v)
            if len(members) * (top - bottom) <= best:
                continue
            var sub = Graph(len(members))
            for i in range(len(members)):
                for w in h.adj[members[i]]:
                    if good[w] > i:
                        sub.add_edge(i, good[w])
            var q = search_from(sub, 0, 12)
            var path = List[Int]()
            for v in q.best:
                path.append(members[v])
            var low = List[Int](length=count, fill=bottom)
            var high = List[Int](length=count, fill=top)
            var size = check_lattice(h, path, low, high)
            if size[0] * size[1] > best:
                best = size[0] * size[1]
                found_M = size[0]
                found_H = size[1]
    print("  G'8 contains L(", found_M, ",", found_H, ")")
    # |G'k| >= M H / 2 at k = 8; lengths without stays obey the same lemma.
    print("  c' >=", lower_constant(8, found_M, found_H))
    print("  c' <=", log2(Float64(3751 + 1)) / 128, "from |G'7| <= 3751")


def main() raises:
    var args = argv()
    var without = len(args) > 1 and String(args[1]) == "--no-stay"
    scan(6)
    check_bound()
    small_history()
    origin_history()
    # G9 of every history contains L(128, 64) (experiments/rooted_growth.mojo).
    print("every history: c >=", lower_constant(9, 128, 64))
    if without:
        no_stay()
