"""Computed length sets on disk, so that paths are searched for only once.

The one line ud - w(d+1), d in D(u), u ~ w says that D on G, for the root r,
is all that U(G, r) needs. So a record holds D and nothing else: G<r1..rk>
is rebuilt from k records in time linear in its size. The record of the roots
r1..rk is D on G<r1..r(k-1)> from rk, in `<store>/ur/r1/r2/.../rk.d`, so
histories with a common prefix share files.

Every history graph is two-coloured, so the lengths at v all have the parity
of dist(r, v), and a set is written as runs "a-b" meaning a, a+2, ..., b. A
gap-free set is one run; nothing assumes that there is only one.

A record may be incomplete. Each length is then found (a path exists), open
(not found and not excluded) or excluded. By monotonicity this brackets the
size of U(G, r), but does not give the graph, so no history goes past it.
"""

from std.os import makedirs
from std.os.path import exists

from unfolding.graph import Graph, Unfolding, unfold_from


comptime RULE = "ur"
"""Undirected, rooted: the only rule the library builds."""
comptime FORMAT = "unfolder-lengths 1"
comptime MOST_VERTICES = 4096
"""A record takes n^2 flags in memory: 32 MB here."""
comptime MOST_NODES = 200_000
"""Larger graphs are counted, not built."""
comptime DEFAULT_BUDGET = 50_000_000
"""Path extensions per search. Building G6 of 0^w takes 1,901,900."""


# --- length sets ----------------------------------------------------------


struct Lengths(Copyable, Movable):
    """D on a graph of n vertices, from one root. Index is v * n + d."""

    var n: Int
    var found: List[Bool]
    var open: List[Bool]
    var searched: Int
    """The largest budget an incomplete record was searched with."""

    def __init__(out self, n: Int):
        self.n = n
        self.found = List[Bool](length=n * n, fill=False)
        self.open = List[Bool](length=n * n, fill=False)
        self.searched = 0

    def exact(self) -> Bool:
        for b in self.open:
            if b:
                return False
        return True

    def table(self) -> List[List[Bool]]:
        """The found lengths in the shape `unfold_from` takes."""
        var out = List[List[Bool]]()
        for v in range(self.n):
            var row = List[Bool](length=self.n, fill=False)
            for d in range(self.n):
                row[d] = self.found[v * self.n + d]
            out.append(row^)
        return out^

    def merge(mut self, other: Self) raises:
        """Keeps everything either one knows."""
        if other.n != self.n:
            raise Error("records of different graphs")
        for i in range(self.n * self.n):
            var mine = self.found[i] or self.open[i]
            var theirs = other.found[i] or other.open[i]
            var seen = self.found[i] or other.found[i]
            if seen and not (mine and theirs):
                raise Error("records contradict each other: a path was found where one was excluded")
            self.found[i] = seen
            self.open[i] = not seen and mine and theirs
        self.searched = max(self.searched, other.searched)


def distances(g: Graph, r: Int) -> List[Int]:
    var dist = List[Int](length=g.size(), fill=-1)
    dist[r] = 0
    var queue: List[Int] = [r]
    var head = 0
    while head < len(queue):
        var v = queue[head]
        head += 1
        for w in g.adj[v]:
            if dist[w] < 0:
                dist[w] = dist[v] + 1
                queue.append(w)
    return dist^


def longest_possible(g: Graph, r: Int) -> Int:
    """A path alternates colours, so it is at most twice the smaller class."""
    var dist = distances(g, r)
    var odd = 0
    for d in dist:
        odd += d & 1
    var even = g.size() - odd
    return min(g.size() - 1, 2 * min(odd, even))


def _walk(g: Graph, v: Int, d: Int, mut used: List[Bool], mut out: Lengths, mut left: Int) -> Bool:
    """False once the budget is spent."""
    out.found[v * out.n + d] = True
    for w in g.adj[v]:
        if not used[w]:
            if left == 0:
                return False
            left -= 1
            used[w] = True
            var done = _walk(g, w, d + 1, used, out, left)
            used[w] = False
            if not done:
                return False
    return True


def search(g: Graph, r: Int, budget: Int = DEFAULT_BUDGET) raises -> Lengths:
    """D by exhaustive search, stopping after `budget` path extensions.

    If it stops early, every length not yet found and not excluded by
    distance, parity or colour counting is left open.
    """
    var n = g.size()
    if n > MOST_VERTICES:
        raise Error("graph too large for a length table: " + String(n) + " vertices")
    var out = Lengths(n)
    var used = List[Bool](length=n, fill=False)
    used[r] = True
    var left = budget
    if not _walk(g, r, 0, used, out, left):
        out.searched = budget
        var dist = distances(g, r)
        var top = longest_possible(g, r)
        for v in range(n):
            if v == r:
                continue
            for d in range(dist[v], top + 1, 2):
                out.open[v * n + d] = not out.found[v * n + d]
    return out^


# --- sizes of the next graph, without building it -------------------------


@fieldwise_init
struct Size(Copyable, Movable):
    var nodes: Int
    var edges: Int


def next_size(g: Graph, lengths: Lengths, upper: Bool = False) -> Size:
    """|U(G, r)| from D: the lower bound, or with `upper` the upper bound.

    Edges are the sum of |D(u)| |N[u]|; nodes are 1 plus the sum over x of
    the size of the merged_set of D over N[x]. The two agree when D is exact.
    """
    var n = lengths.n
    var nodes = 1
    var edges = 0
    var merged_set = List[Bool](length=n, fill=False)
    for x in range(n):
        for d in range(n):
            var i = x * n + d
            var here = lengths.found[i] or (upper and lengths.open[i])
            merged_set[d] = here
            if here:
                edges += 1 + len(g.adj[x])
        for u in g.adj[x]:
            for d in range(n):
                var i = u * n + d
                if lengths.found[i] or (upper and lengths.open[i]):
                    merged_set[d] = True
        for d in range(n):
            nodes += Int(merged_set[d])
    return Size(nodes, edges)


# --- words ----------------------------------------------------------------


def word_text(word: List[Int]) -> String:
    """The canonical name of a node: its letters joined by dots."""
    var out = String("")
    for i in range(len(word)):
        out += ("." if i > 0 else "") + String(word[i])
    return out


def parse_word(text: String) raises -> List[Int]:
    """Reads "0.1.12", or "0112" when every letter is one digit."""
    var out = List[Int]()
    if "." in text:
        for part in text.split("."):
            out.append(Int(String(part)))
    else:
        for c in text.codepoint_slices():
            out.append(Int(String(c)))
    if len(out) == 0:
        raise Error("empty word")
    return out^


def find_word(words: List[List[Int]], word: List[Int]) raises -> Int:
    for i in range(len(words)):
        if len(words[i]) == len(word):
            var same = True
            for j in range(len(word)):
                if words[i][j] != word[j]:
                    same = False
                    break
            if same:
                return i
    raise Error("no node " + word_text(word))


# --- files ----------------------------------------------------------------


def record_path(store: String, roots: List[String]) raises -> String:
    var path = store + "/" + RULE
    for r in roots:
        path += "/" + word_text(parse_word(r))
    return path + ".d"


def _hash(g: Graph) -> UInt64:
    """Of the numbered graph, so a record is not read against another one."""
    var total: UInt64 = UInt64(g.size()) * 0x9E3779B97F4A7C15
    for a in range(g.size()):
        for b in g.adj[a]:
            if a < b:
                var x = UInt64(a * MOST_NODES + b) + 0x9E3779B97F4A7C15
                x = (x ^ (x >> 30)) * 0xBF58476D1CE4E5B9
                x = (x ^ (x >> 27)) * 0x94D049BB133111EB
                total += x ^ (x >> 31)
    return total


def _edges(g: Graph) -> Int:
    var total = 0
    for v in range(g.size()):
        total += len(g.adj[v])
    return total // 2


def _runs(flags: List[Bool], v: Int, n: Int) -> String:
    var out = String("")
    var d = 0
    while d < n:
        if flags[v * n + d]:
            var end = d
            while end + 2 < n and flags[v * n + end + 2]:
                end += 2
            out += (" " if out != "" else "") + String(d)
            if end > d:
                out += "-" + String(end)
            # The other parity is empty in a two-coloured graph.
            d = end + 1
        else:
            d += 1
    return out


def _header(g: Graph, roots: List[String]) raises -> String:
    var names = String("")
    for r in roots:
        names += " " + word_text(parse_word(r))
    return (
        FORMAT + "\n"
        + "rule " + RULE + "\n"
        + "roots" + names + "\n"
        + "graph " + String(g.size()) + " " + String(_edges(g)) + " " + String(_hash(g)) + "\n"
    )


def encode(g: Graph, roots: List[String], lengths: Lengths) raises -> String:
    """One line per vertex in colex order: the found runs, then ? and the open ones."""
    var out = _header(g, roots)
    if lengths.exact():
        out += "exact yes\n"
    else:
        out += "exact no, searched " + String(lengths.searched) + "\n"
    for v in range(lengths.n):
        out += _runs(lengths.found, v, lengths.n)
        var open = _runs(lengths.open, v, lengths.n)
        if open != "":
            out += " ? " + open
        out += "\n"
    return out + "end\n"


def decode(text: String, g: Graph, roots: List[String]) raises -> Lengths:
    """Reads a record and checks it against the graph and root it is for."""
    var n = g.size()
    var lines = text.split("\n")
    var head = _header(g, roots)
    var expected = head.split("\n")
    if len(lines) < n + 6 or String(lines[n + 5]) != "end":
        raise Error("record is cut short or has the wrong number of lines")
    for i in range(4):
        if String(lines[i]) != String(expected[i]):
            raise Error("record is for something else: " + String(lines[i]) + " (expected " + String(expected[i]) + ")")
    var out = Lengths(n)
    var status = String(lines[4])
    if status.startswith("exact no, searched "):
        out.searched = Int(String(status.split(" ")[3]))
    elif status != "exact yes":
        raise Error("unknown status: " + status)
    for v in range(n):
        var is_open = False
        for part in String(lines[v + 5]).split(" "):
            var token = String(part)
            if token == "":
                continue
            if token == "?":
                is_open = True
                continue
            var ends = token.split("-")
            var a = Int(String(ends[0]))
            var b = Int(String(ends[len(ends) - 1]))
            if a < 0 or b >= n or a > b or (b - a) & 1:
                raise Error("bad run " + token)
            for d in range(a, b + 1, 2):
                if is_open:
                    out.open[v * n + d] = True
                else:
                    out.found[v * n + d] = True
    # Necessary conditions, cheap to check. The root itself is the only vertex
    # whose whole set is {0}.
    var root = -1
    for v in range(n):
        if out.found[v * n]:
            if root >= 0:
                raise Error("two roots in the record")
            root = v
    if root < 0:
        raise Error("no root in the record")
    var dist = distances(g, root)
    var top = longest_possible(g, root)
    for v in range(n):
        for d in range(n):
            var i = v * n + d
            if out.found[i] or out.open[i]:
                if (d - dist[v]) & 1 or d < dist[v] or d > top or (v == root and d > 0):
                    raise Error("impossible length " + String(d) + " at vertex " + String(v))
            if out.found[i] and out.open[i]:
                raise Error("a length is both found and open")
    return out^


def _read(path: String) raises -> String:
    with open(path, "r") as f:
        return f.read()


def load(store: String, roots: List[String], g: Graph, root: Int) raises -> Optional[Lengths]:
    var path = record_path(store, roots)
    if not exists(path):
        return None
    var out = decode(_read(path), g, roots)
    if not out.found[root * out.n]:
        raise Error(path + " was computed from another root")
    return out^


def save(store: String, roots: List[String], g: Graph, lengths: Lengths) raises:
    """Writes a record, keeping whatever an earlier one already knew."""
    var path = record_path(store, roots)
    var merged = lengths.copy()
    if exists(path):
        merged.merge(decode(_read(path), g, roots))
    var parts = path.split("/")
    var folder = String("")
    for i in range(len(parts) - 1):
        folder += String(parts[i]) + "/"
    makedirs(folder, exist_ok=True)
    var text = encode(g, roots, merged)
    with open(path, "w") as f:
        f.write(text)


# --- histories ------------------------------------------------------------


def lengths_for(
    store: String, roots: List[String], g: Graph, root: Int, budget: Int = DEFAULT_BUDGET
) raises -> Lengths:
    """D from the store, or searched for and then stored.

    An exact record is never searched again. An incomplete one is, when the
    budget is larger than any it has had; what the two know is kept.
    """
    var stored = load(store, roots, g, root)
    if stored and (stored.value().exact() or stored.value().searched >= budget):
        return stored.take()
    save(store, roots, g, search(g, root, budget))
    var kept = load(store, roots, g, root)
    return kept.take()


struct Stored(Movable):
    """G<r1..rk> and the words that name its nodes."""

    var graph: Graph
    var words: List[List[Int]]

    def __init__(out self):
        """G1."""
        self.graph = Graph(1)
        self.words = [[0]]


def history_graph(
    store: String, roots: List[String], budget: Int = DEFAULT_BUDGET, most_nodes: Int = MOST_NODES
) raises -> Stored:
    """G<r1..rk>, searching only for what the store does not have.

    Raises before building a graph of more than `most_nodes` nodes, and at a
    record that is incomplete, since the graph after it is not known.
    """
    var h = Stored()
    var so_far = List[String]()
    for r in roots:
        so_far.append(r)
        var root = find_word(h.words, parse_word(r))
        var lengths = lengths_for(store, so_far, h.graph, root, budget)
        var low = next_size(h.graph, lengths)
        var step = "G" + String(len(so_far) + 1)
        if not lengths.exact():
            var high = next_size(h.graph, lengths, upper=True)
            raise Error(
                step + " is not known exactly: between " + String(low.nodes) + " and "
                + String(high.nodes) + " nodes, " + String(low.edges) + " and "
                + String(high.edges) + " edges"
            )
        if low.nodes > most_nodes:
            raise Error(
                step + " has " + String(low.nodes) + " nodes and " + String(low.edges)
                + " edges, above the limit of " + String(most_nodes) + " nodes"
            )
        var u = unfold_from(h.graph, root, lengths.table())
        var words = List[List[Int]]()
        for i in range(len(u.depth)):
            var word = h.words[u.vertex[i]].copy()
            word.append(u.depth[i])
            words.append(word^)
        h.words = words^
        h.graph = u.graph.copy()
    return h^
