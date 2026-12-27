"""Unfolding under other repeat rules (docs/memories.md).

Independent of the Mojo library except for the isomorphism test. From research/:

    mojo run -I mojo experiments/memories.mojo

Every search has a budget of walk steps, and every history a cap on the number
of vertices. A row marked "cut off" holds lower bounds only.
"""

from unfolding.graph import Graph
from unfolding.symmetry import isomorphic


# A memory: 1 = no repeated vertex (the current rule), m >= 2 = no repeated m
# vertices in a row, TRAIL = a repeated edge, in either direction.
comptime TRAIL = 0
comptime BUDGET = 100_000_000
comptime VERTEX_CAP = 3000

comptime Adj = List[List[Int]]


struct Search(Movable):
    var n: Int
    var memory: Int
    var seen: List[List[Bool]]
    """Entry `seen[v]`: by length d, whether an admitted walk of d steps ends at v."""
    var used: Dict[Int, Bool]
    var walk: List[Int]
    var steps: Int

    def __init__(out self, n: Int, memory: Int):
        self.n = n
        self.memory = memory
        self.seen = List[List[Bool]]()
        for _ in range(n):
            self.seen.append(List[Bool]())
        self.used = Dict[Int, Bool]()
        self.walk = List[Int]()
        self.steps = 0

    def key(self, w: Int) -> Int:
        """What appending w to the walk uses, to see if it repeats, or -1."""
        var size = len(self.walk)
        if self.memory == TRAIL:
            if size == 0:
                return -1
            var u = self.walk[size - 1]
            return min(u, w) * self.n + max(u, w)
        if size + 1 < self.memory:
            return -1
        var code = 0
        for i in range(size - self.memory + 1, size):
            code = code * self.n + self.walk[i]
        return code * self.n + w

    def visit(mut self, g: Adj, w: Int) raises:
        if self.steps >= BUDGET:
            return
        var k = self.key(w)
        if k >= 0:
            if k in self.used and self.used[k]:
                return
            self.used[k] = True
        self.steps += 1
        var d = len(self.walk)
        while len(self.seen[w]) <= d:
            self.seen[w].append(False)
        self.seen[w][d] = True
        self.walk.append(w)
        self.visit(g, w)  # a stay
        for x in g[w]:
            self.visit(g, x)
        _ = self.walk.pop()
        if k >= 0:
            self.used[k] = False


struct Step(Movable):
    var graph: Adj
    var vertex: List[Int]
    var depth: List[Int]
    var longest: Int
    var steps: Int

    def __init__(out self, var graph: Adj, var vertex: List[Int], var depth: List[Int], longest: Int, steps: Int):
        self.graph = graph^
        self.vertex = vertex^
        self.depth = depth^
        self.longest = longest
        self.steps = steps


def edges(g: Adj) -> Int:
    var total = 0
    for row in g:
        total += len(row)
    return total // 2


def top_degree(g: Adj) -> Int:
    var top = 0
    for row in g:
        top = max(top, len(row))
    return top


def unfold(g: Adj, r: Int, memory: Int) raises -> Step:
    """U(G, r) under `memory`: ud - w(d+1) for d in D(u) and w in N[u]."""
    var s = Search(len(g), memory)
    s.visit(g, r)
    var deepest = 0
    for row in s.seen:
        deepest = max(deepest, len(row))
    var n = len(g)
    var index = List[Int](length=(deepest + 1) * n, fill=-1)
    index[r] = 0
    for u in range(n):
        for d in range(len(s.seen[u])):
            if s.seen[u][d]:
                index[(d + 1) * n + u] = 0
                for w in g[u]:
                    index[(d + 1) * n + w] = 0
    var vertex = List[Int]()
    var depth = List[Int]()
    for d in range(deepest + 1):
        for v in range(n):
            if index[d * n + v] == 0:
                index[d * n + v] = len(vertex)
                vertex.append(v)
                depth.append(d)
    var h = Adj()
    for _ in range(len(vertex)):
        h.append(List[Int]())
    for u in range(n):
        for d in range(len(s.seen[u])):
            if s.seen[u][d]:
                var a = index[d * n + u]
                var b = index[(d + 1) * n + u]
                h[a].append(b)
                h[b].append(a)
                for w in g[u]:
                    var c = index[(d + 1) * n + w]
                    h[a].append(c)
                    h[c].append(a)
    return Step(h^, vertex^, depth^, deepest - 1, s.steps)


def name(memory: Int) -> String:
    if memory == TRAIL:
        return "trail (repeated edge)"
    if memory == 1:
        return "path (repeated vertex)"
    return String("repeated run of ", memory, " vertices")


def history(memory: Int) raises:
    """Sizes along the history that always roots at the origin."""
    print(name(memory))
    var g: Adj = [List[Int]()]
    for k in range(2, 12):
        var next = unfold(g, 0, memory)
        var cut = next.steps >= BUDGET
        print(
            "  G", k, ": nodes ", len(next.graph), ", edges ", edges(next.graph),
            ", max degree ", top_degree(next.graph), ", longest walk on G", k - 1,
            " ", next.longest, "  [cut off]" if cut else "", sep="",
        )
        if cut or len(next.graph) > VERTEX_CAP:
            return
        g = next.graph.copy()


# -------------------------------------- repeated directed edge, in closed form


def interval_theorem(most: Int, arcs: Int) raises:
    """D(u) = every length from dist(r, u) to A - dist(r, u), A = 2|E| + |V|,
    when no directed edge may repeat (a stay counts as one)."""
    var graphs = rooted_graphs(most)
    var checked = 0
    for g in graphs:
        var total = 2 * edges(g) + len(g)
        if total > arcs:
            continue
        var s = Search(len(g), 2)
        s.visit(g, 0)
        if s.steps >= BUDGET:
            continue
        var dist = distances(g, 0)
        for u in range(len(g)):
            for d in range(total + 2):
                var found = d < len(s.seen[u]) and s.seen[u][d]
                if found != (dist[u] <= d and d <= total - dist[u]):
                    raise Error("interval theorem fails: " + describe(g))
        checked += 1
    print("interval theorem holds on", checked, "rooted graphs with at most", most, "vertices and", arcs, "directed edges")


def distances(g: Adj, r: Int) -> List[Int]:
    var dist = List[Int](length=len(g), fill=-1)
    dist[r] = 0
    var queue: List[Int] = [r]
    var head = 0
    while head < len(queue):
        var v = queue[head]
        head += 1
        for w in g[v]:
            if dist[w] < 0:
                dist[w] = dist[v] + 1
                queue.append(w)
    return dist^


def closed_form(g: Adj, r: Int) -> Adj:
    """U(G, r) under "repeated directed edge", from distances alone."""
    var n = len(g)
    var total = 2 * edges(g) + n
    var dist = distances(g, r)
    var index = List[Int](length=(total + 2) * n, fill=-1)
    var count = 0
    for d in range(total + 2):
        for w in range(n):
            if dist[w] <= d and d <= (total + 1 if w == r else total + 2 - dist[w]):
                index[d * n + w] = count
                count += 1
    var h = Adj()
    for _ in range(count):
        h.append(List[Int]())
    for u in range(n):
        for d in range(dist[u], total - dist[u] + 1):
            var a = index[d * n + u]
            var near = g[u].copy()
            near.append(u)
            for w in near:
                var b = index[(d + 1) * n + w]
                h[a].append(b)
                h[b].append(a)
    return h^


def two_ahead(g: Adj) -> Tuple[Int, Int, Int, Int]:
    """Nodes and edges of the next graph and of the one after it, counted from
    this one by the sums of docs/memories.md. For graphs of the always-origin history."""
    var n = len(g)
    var total = 2 * edges(g) + n
    var dist = distances(g, 0)
    var s = 0
    var t = 0
    for u in range(n):
        s += dist[u]
        t += dist[u] * (len(g[u]) + 1)
    var n1 = n * (total + 3) - 2 * s - 1
    var e1 = total * (total + 1) - 2 * t
    # Sums over the nodes of the next graph, one vertex of this one at a time.
    var s1 = 0
    var t1 = 0
    for w in range(n):
        var low = dist[w]
        var high = total + 1 if w == 0 else total + 2 - dist[w]
        s1 += (low + high) * (high - low + 1) // 2
        # the lengths D(w) = [dist, total - dist], each giving deg + 1 edges
        var last = total - dist[w]
        t1 += (len(g[w]) + 1) * ((last + 1) * (last + 1) - low * low)
    t1 += s1
    var total1 = 2 * e1 + n1
    return (n1, e1, n1 * (total1 + 3) - 2 * s1 - 1, total1 * (total1 + 1) - 2 * t1)


def arc_history() raises:
    """Sizes along the always-origin history, "repeated directed edge". G1 to G4 are
    built; G5 and G6 are only counted."""
    var g: Adj = [List[Int]()]
    var from_g3 = (0, 0, 0, 0)
    for k in range(2, 5):
        if k == 4:
            from_g3 = two_ahead(g)
        g = closed_form(g, 0)
        print("  G", k, ": nodes ", len(g), ", edges ", edges(g), ", max degree ", top_degree(g), sep="")
    var ahead = two_ahead(g)
    if from_g3[0] != len(g) or from_g3[1] != edges(g) or from_g3[2] != ahead[0] or from_g3[3] != ahead[1]:
        raise Error("the counting formulas disagree with the built graph")
    print("  G5: nodes ", ahead[0], ", edges ", ahead[1], sep="")
    print("  G6: nodes ", ahead[2], ", edges ", ahead[3], sep="")


# ------------------------------------------------- one memory for all branches


def shared_history():
    """A walk is cut when any branch has already gone on from its vertex, so
    only the shortest lengths go on: D(u) = {dist(u)}."""
    print("one shared memory")
    var g: Adj = [List[Int]()]
    for k in range(2, 12):
        var n = len(g)
        var dist = distances(g, 0)
        var index = List[Int](length=(n + 2) * n, fill=-1)
        index[0] = 0
        for u in range(n):
            index[(dist[u] + 1) * n + u] = 0
            for w in g[u]:
                index[(dist[u] + 1) * n + w] = 0
        var count = 0
        for i in range(len(index)):
            if index[i] == 0:
                index[i] = count
                count += 1
        var h = Adj()
        for _ in range(count):
            h.append(List[Int]())
        for u in range(n):
            var a = index[dist[u] * n + u]
            var near = g[u].copy()
            near.append(u)
            for w in near:
                var b = index[(dist[u] + 1) * n + w]
                h[a].append(b)
                h[b].append(a)
        g = h^
        print("  G", k, ": nodes ", len(g), ", edges ", edges(g), sep="")


# ------------------------------------------------- macro steps joined together


def towers(copy_edges: Bool) raises:
    """H' = H plus U(H, newest origin), joined by copy edges or by projection
    edges. The next walk starts at the origin of the newest level."""
    print("tower joined by", "copy edges" if copy_edges else "projection edges")
    var h: Adj = [List[Int]()]
    var root = 0
    for k in range(2, 9):
        var next = unfold(h, root, 1)
        if next.steps >= BUDGET:
            print("  H", k, ": cut off", sep="")
            return
        var base = len(h)
        for row in next.graph:
            var shifted = List[Int]()
            for w in row:
                shifted.append(w + base)
            h.append(shifted^)
        var first = List[Bool](length=base, fill=True)
        for i in range(len(next.vertex)):
            var v = next.vertex[i]
            if copy_edges:
                if not first[v]:
                    continue
                first[v] = False
            h[v].append(base + i)
            h[base + i].append(v)
        root = base
        print(
            "  H", k, ": nodes ", len(h), " (newest level ", len(next.graph), "), edges ", edges(h),
            ", longest path on H", k - 1, " ", next.longest, sep="",
        )
        if len(h) > VERTEX_CAP:
            return


# ------------------------------------------------- is a step reversible?


def code(g: Adj, order: List[Int]) -> Int:
    """The adjacency matrix read in the given vertex order, as bits."""
    var bits = 0
    var n = len(g)
    var place = List[Int](length=n, fill=0)
    for i in range(n):
        place[order[i]] = i
    for u in range(n):
        for w in g[u]:
            var a = place[u]
            var b = place[w]
            if a < b:
                bits |= 1 << (b * (b - 1) // 2 + a)
    return bits


def canonical(g: Adj, mut order: List[Int], k: Int) -> Int:
    """The least code over orders that keep vertex 0 first."""
    var n = len(g)
    if k == n:
        return code(g, order)
    var best = Int.max
    for i in range(k, n):
        order.swap_elements(k, i)
        best = min(best, canonical(g, order, k + 1))
        order.swap_elements(k, i)
    return best


def rooted_graphs(most: Int) -> List[Adj]:
    """Every connected graph with a root (vertex 0) on at most `most` vertices."""
    var all: List[Adj] = [[List[Int]()]]
    var last = 0
    for n in range(2, most + 1):
        var found = Dict[Int, Bool]()
        var end = len(all)
        for i in range(last, end):
            for mask in range(1, 1 << (n - 1)):
                var g = all[i].copy()
                g.append(List[Int]())
                for v in range(n - 1):
                    if mask >> v & 1:
                        g[v].append(n - 1)
                        g[n - 1].append(v)
                # Removing a non-root leaf of a spanning tree shows that
                # every rooted connected graph arises this way.
                var order = List[Int]()
                for v in range(n):
                    order.append(v)
                var key = canonical(g, order, 1)
                if key not in found:
                    found[key] = True
                    all.append(g^)
        last = end
    return all^


def as_graph(g: Adj) -> Graph:
    var out = Graph(len(g))
    for u in range(len(g)):
        for w in g[u]:
            if u < w:
                out.add_edge(u, w)
    return out^


def unrooted_code(g: Adj) -> Int:
    var best = Int.max
    for r in range(len(g)):
        var order = List[Int]()
        for v in range(len(g)):
            order.append(v)
        order.swap_elements(0, r)
        best = min(best, canonical(g, order, 1))
    return best


def reversibility(memory: Int, most: Int) raises:
    """Do two different rooted graphs ever unfold to isomorphic graphs?"""
    var graphs = rooted_graphs(most)
    var images = List[Adj]()
    var groups = Dict[String, List[Int]]()
    var clashes = 0
    var other_graph = 0
    var cut = 0
    var shown = 0
    for i in range(len(graphs)):
        var u = unfold(graphs[i], 0, memory)
        if u.steps >= BUDGET:
            cut += 1
            images.append(Adj())
            continue
        var degrees = List[Int]()
        for row in u.graph:
            degrees.append(len(row))
        sort(degrees)
        var key = String(len(u.graph))
        for d in degrees:
            key += String(",", d)
        if key not in groups:
            groups[key] = List[Int]()
        for j in groups[key]:
            if isomorphic(as_graph(images[j]), as_graph(u.graph)):
                clashes += 1
                if unrooted_code(graphs[i]) != unrooted_code(graphs[j]) or len(graphs[i]) != len(graphs[j]):
                    other_graph += 1
                    if shown < 2:
                        shown += 1
                        print("    same image:", describe(graphs[j]), "and", describe(graphs[i]))
                break
        groups[key].append(i)
        images.append(u.graph.copy())
    print(
        "  ", name(memory), ": ", len(graphs), " rooted graphs on <= ", most, " vertices, ",
        clashes, " share an image with an earlier one, ", other_graph, " of them from another graph, ",
        cut, " cut off", sep="",
    )


def describe(g: Adj) -> String:
    var out = String(len(g), " vertices, edges")
    for u in range(len(g)):
        for w in g[u]:
            if u < w:
                out += String(" ", u, "-", w)
    return out


def main() raises:
    var memories: List[Int] = [1, TRAIL, 2, 3]
    for memory in memories:
        history(memory)
    shared_history()
    interval_theorem(4, 16)
    interval_theorem(6, 18)
    print("closed form against search, G2 and G3:")
    var seed: Adj = [List[Int]()]
    for _ in range(2):
        var searched = unfold(seed, 0, 2)
        var formula = closed_form(seed, 0)
        if searched.graph.__len__() != len(formula) or not isomorphic(as_graph(searched.graph), as_graph(formula)):
            raise Error("closed form differs")
        seed = formula^
    print("  equal")
    print("repeated directed edge, exact")
    arc_history()
    towers(True)
    towers(False)
    print("is one step reversible?")
    reversibility(1, 6)
    reversibility(TRAIL, 5)
