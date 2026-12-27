"""A second, separate implementation of U(G, r), used to re-check the headline
claims on the histories 0^w, 01^w, (01)^w up to G5 and to compare with the
library. It is kept as plain as possible and takes only `unfold` from the
library, for the comparison.

Run from research/: mojo run -I mojo mojo/check_claims.mojo
"""

from std.testing import assert_equal, assert_true

from unfolding.graph import Graph, unfold


struct Plain(Copyable, Movable):
    """A graph whose nodes are depth words, "0" for the single vertex."""

    var words: List[String]
    var ids: Dict[String, Int]
    var adj: List[List[Int]]

    def __init__(out self):
        self.words = List[String]()
        self.ids = Dict[String, Int]()
        self.adj = List[List[Int]]()

    def node(mut self, word: String) raises -> Int:
        if word not in self.ids:
            self.ids[word] = len(self.words)
            self.words.append(word)
            self.adj.append(List[Int]())
        return self.ids[word]

    def join(mut self, a: Int, b: Int):
        for x in self.adj[a]:
            if x == b:
                return
        self.adj[a].append(b)
        self.adj[b].append(a)


def walk(g: Plain, v: Int, d: Int, mut seen: List[Bool], mut lengths: List[List[Bool]]):
    lengths[v][d] = True
    for w in g.adj[v]:
        if not seen[w]:
            seen[w] = True
            walk(g, w, d + 1, seen, lengths)
            seen[w] = False


def path_lengths(g: Plain, r: Int) -> List[List[Bool]]:
    """D[v][d]: a self-avoiding path of length d goes r -> v."""
    var n = len(g.words)
    var lengths = List[List[Bool]]()
    for _ in range(n):
        lengths.append(List[Bool](length=n + 1, fill=False))
    var seen = List[Bool](length=n, fill=False)
    seen[r] = True
    walk(g, r, 0, seen, lengths)
    return lengths^


def plain_unfold(g: Plain, r: Int, lengths: List[List[Bool]]) raises -> Plain:
    """Edges (u, d) - (w, d + 1) for d in D(u) and w in N[u]."""
    var h = Plain()
    _ = h.node(g.words[r] + ".0")
    for u in range(len(g.words)):
        for d in range(len(g.words)):
            if lengths[u][d]:
                var a = h.node(g.words[u] + "." + String(d))
                h.join(a, h.node(g.words[u] + "." + String(d + 1)))
                for w in g.adj[u]:
                    h.join(a, h.node(g.words[w] + "." + String(d + 1)))
    return h^


def distances(g: Plain, r: Int) -> List[Int]:
    var dist = List[Int](length=len(g.words), fill=-1)
    dist[r] = 0
    var queue: List[Int] = [r]
    var head = 0
    while head < len(queue):
        var u = queue[head]
        head += 1
        for v in g.adj[u]:
            if dist[v] < 0:
                dist[v] = dist[u] + 1
                queue.append(v)
    return dist^


def smallest(row: List[Bool]) -> Int:
    for d in range(len(row)):
        if row[d]:
            return d
    return -1


def largest(row: List[Bool]) -> Int:
    for d in range(len(row) - 1, -1, -1):
        if row[d]:
            return d
    return -1


def gap_free(lengths: List[List[Bool]]) -> Bool:
    """Every nonempty D(v) is {min, min + 2, ..., max}."""
    for row in lengths:
        var low = smallest(row)
        if low < 0:
            continue
        for d in range(low, largest(row) + 1):
            if row[d] != ((d - low) % 2 == 0):
                return False
    return True


def letter_rule(g: Plain, r: Int, lengths: List[List[Bool]], x: Int) -> List[Bool]:
    """Depths d with (x, d) a node of U(G, r), predicted from (e, l, M).
    Valid when D is gap-free and G is two-colourable."""
    var e = distances(g, r)[x]
    var out = List[Bool](length=len(g.words) + 1, fill=False)
    if x == r:
        out[0] = True
    var near = -1
    for u in g.adj[x]:
        near = max(near, largest(lengths[u]))
    if near >= 0:
        for d in range(e if x != r else 2, near + 2, 2):
            out[d] = True
    var own = largest(lengths[x])
    if own >= 0:
        for d in range(e + 1, own + 2, 2):
            out[d] = True
    return out^


def same_as_library(plain: Plain, g: Graph, words: List[String]) raises:
    """The same nodes, by word, and the same edges."""
    assert_equal(len(plain.words), g.size())
    for i in range(g.size()):
        assert_true(words[i] in plain.ids, words[i])
        var p = plain.ids[words[i]]
        assert_equal(len(plain.adj[p]), len(g.adj[i]))
        for j in g.adj[i]:
            var q = plain.ids[words[j]]
            var found = False
            for x in plain.adj[p]:
                if x == q:
                    found = True
            assert_true(found, words[i] + " - " + words[j])


def main() raises:
    var histories: List[String] = ["00000", "01111", "01010"]
    var longest_wanted: List[List[Int]] = [[0, 1, 2, 7, 24], [0, 1, 3, 7, 17], [0, 1, 2, 8, 23]]
    for h in range(3):
        var letters = histories[h]
        var g = Plain()
        _ = g.node("0")
        var r = 0
        # The same history in the library, with the word of each node.
        var lib = Graph(1)
        var lib_words: List[String] = ["0"]
        var lib_r = 0
        for k in range(5):
            var lengths = path_lengths(g, r)
            var longest = 0
            var edges = 0
            var predicted_edges = 0
            for v in range(len(g.words)):
                longest = max(longest, largest(lengths[v]))
                edges += len(g.adj[v])
                for d in range(len(g.words)):
                    if lengths[v][d]:
                        predicted_edges += len(g.adj[v]) + 1
            assert_equal(longest, longest_wanted[h][k])
            assert_true(gap_free(lengths))
            same_as_library(g, lib, lib_words)

            var u = plain_unfold(g, r, lengths)
            var u_edges = 0
            for row in u.adj:
                u_edges += len(row)
            assert_equal(u_edges // 2, predicted_edges)

            var dist = distances(g, r)
            for x in range(len(g.words)):
                var rule = letter_rule(g, r, lengths, x)
                for d in range(len(g.words) + 1):
                    assert_equal(rule[d], g.words[x] + "." + String(d) in u.ids)
                if k > 0 and letters == "01111":
                    var last = atol(String(g.words[x].split(".")[k]))
                    assert_equal(dist[x], 0 if x == r else last + 1)
                if k > 0 and letters == "00000":
                    assert_equal(dist[x], atol(String(g.words[x].split(".")[k])))
            print(letters, " nodes", len(g.words), " edges", edges // 2, " longest", longest)

            if k < 4:
                var letter = String(letters[byte = k + 1])
                var next = u.ids[g.words[r] + "." + letter]
                var built = unfold(lib, lib_r)
                var words = List[String]()
                var lib_next = -1
                for i in range(built.graph.size()):
                    words.append(lib_words[built.vertex[i]] + "." + String(built.depth[i]))
                    if built.vertex[i] == lib_r and built.depth[i] == atol(letter):
                        lib_next = i
                lib = built.graph.copy()
                lib_words = words^
                lib_r = lib_next
                g = u^
                r = next
    print("all checks passed")
