"""Does the loop-closing rule keep the asynchronous property?

Step k+2 may start once step k+1 has built its root (at depth d0), and runs one
substep behind it. At its substep s+1 it follows the arrows of a node it reached
in s steps, so all of them must have been built by substep d0+s+1.
See ../docs/other-rules/variants.md. Run with `mojo run experiments/loop_async.mojo` from
`research/`.
"""

from std.random import seed, random_ui64


struct Built(Copyable, Movable):
    """U(G, r), with the substep at which each node and arrow first appears."""

    var out: List[List[Int]]
    var when: List[List[Int]]
    var depth: List[Int]

    def __init__(out self):
        self.out = List[List[Int]]()
        self.when = List[List[Int]]()
        self.depth = List[Int]()

    def node(mut self, mut index: List[Int], key: Int, d: Int) -> Int:
        if index[key] < 0:
            index[key] = len(self.out)
            self.out.append(List[Int]())
            self.when.append(List[Int]())
            self.depth.append(d)
        return index[key]

    def arrow(mut self, a: Int, b: Int, t: Int):
        for i in range(len(self.out[a])):
            if self.out[a][i] == b:
                self.when[a][i] = min(self.when[a][i], t)
                return
        self.out[a].append(b)
        self.when[a].append(t)


def distances(adj: List[List[Int]], r: Int) -> List[Int]:
    var dist = List[Int](length=len(adj), fill=-1)
    dist[r] = 0
    var queue: List[Int] = [r]
    var i = 0
    while i < len(queue):
        var u = queue[i]
        i += 1
        for w in adj[u]:
            if dist[w] < 0:
                dist[w] = dist[u] + 1
                queue.append(w)
    return dist^


def walk(
    adj: List[List[Int]],
    v: Int,
    d: Int,
    home: List[Int],
    mut first: List[Int],
    mut index: List[Int],
    mut h: Built,
):
    var n = len(adj)
    var ends = adj[v].copy()
    ends.append(v)
    for w in ends:
        var a = index[d * n + v]
        var b = h.node(index, (d + 1) * n + w, d + 1)
        h.arrow(a, b, d + 1)
        if first[w] >= 0:
            # Return to the first visit of this walk, or to the copy node.
            var to = home[w] if len(home) > 0 else first[w]
            h.arrow(b, h.node(index, to * n + w, to), d + 1)
        else:
            first[w] = d + 1
            walk(adj, w, d + 1, home, first, index, h)
            first[w] = -1


def unfold(adj: List[List[Int]], r: Int, to_copy: Bool) -> Built:
    var n = len(adj)
    var home = distances(adj, r) if to_copy else List[Int]()
    var first = List[Int](length=n, fill=-1)
    var index = List[Int](length=(n + 1) * n, fill=-1)
    var h = Built()
    _ = h.node(index, r, 0)
    first[r] = 0
    walk(adj, r, 0, home, first, index, h)
    return h^


def late_roots(h: Built, both_ways: Bool) -> Int:
    """How many roots of U(G, r) make the next step wait for an arrow."""
    var n = len(h.out)
    var adj = h.out.copy()
    var when = h.when.copy()
    if both_ways:
        for a in range(n):
            for i in range(len(h.out[a])):
                var b = h.out[a][i]
                adj[b].append(a)
                when[b].append(h.when[a][i])
    var late = 0
    for r in range(n):
        var dist = distances(adj, r)
        var waits = False
        for v in range(n):
            if dist[v] >= 0:
                for t in when[v]:
                    waits = waits or t > h.depth[r] + dist[v] + 1
        late += Int(waits)
    return late


def undirected(h: Built) -> List[List[Int]]:
    var adj = h.out.copy()
    for a in range(len(h.out)):
        for b in h.out[a]:
            if a not in adj[b]:
                adj[b].append(a)
    return adj^


def report(name: String, cases: Int, late: List[Int]):
    print(name, "-", cases, "unfoldings")
    print("  late roots: arrows followed forwards", late[0], "| both ways", late[1])


def main():
    var names: List[String] = ["first visit", "copy node"]
    for to_copy in [False, True]:
        var label = names[Int(to_copy)]

        # Every history from one vertex, unfolding inputs G1..G5.
        var level: List[List[List[Int]]] = [[List[Int]()]]
        var cases = 0
        var late: List[Int] = [0, 0]
        for _ in range(5):
            var next = List[List[List[Int]]]()
            for g in level:
                for r in range(len(g)):
                    var h = unfold(g, r, to_copy)
                    cases += 1
                    late[0] += late_roots(h, False)
                    late[1] += late_roots(h, True)
                    next.append(h.out.copy())
            level = next^
        report(String("histories, return to ", label), cases, late)

        # Arbitrary directed graphs as input, not only those of a history.
        seed(1)
        late = [0, 0]
        for _ in range(20000):
            var n = Int(random_ui64(1, 6))
            var g = List[List[Int]]()
            for u in range(n):
                g.append(List[Int]())
                for w in range(n):
                    if u != w and random_ui64(0, 99) < 35:
                        g[u].append(w)
            var h = unfold(g, Int(random_ui64(0, UInt64(n - 1))), to_copy)
            late[0] += late_roots(h, False)
            late[1] += late_roots(h, True)
        report(String("random digraphs, return to ", label), 20000, late)

    # The rule walked both ways from the start: G1, G2, then G3 about the origin.
    var g2 = unfold([List[Int]()], 0, False)
    var g3 = unfold(undirected(g2), 0, False)
    print("both ways throughout: late roots of G3 =", late_roots(g3, True))
    var adj = undirected(g3)
    for w in adj[0]:
        print("  origin of G3 has a neighbour at depth", g3.depth[w])
