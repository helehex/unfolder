"""Checks the definition in ../docs/rule/notation.md.

A graph is a reflexive digraph: every vertex has an arrow to itself, so a stay
is an ordinary arrow. D(u) holds the lengths of the self-avoiding paths that
start at a start vertex and end at u. Unfolding is one line,

    U = { ud -> w(d+1) : u -> w, d in D(u) },

and nothing else: the nodes are the ends of these arrows. Self-contained; run
with `mojo run experiments/notation.mojo` from `research/`. Tested with Mojo
1.3.0.
"""


struct Graph(Copyable, Movable):
    var succ: List[List[Int]]
    """succ[u] holds every w with u -> w, u itself included."""
    var words: List[List[Int]]
    """words[v] is the depth word of v."""
    var starts: List[Int]

    def __init__(out self):
        """G1: one vertex, named 0, with its stay."""
        self.succ = [[0]]
        self.words = [[0]]
        self.starts = [0]


def _walk(g: Graph, v: Int, d: Int, mut used: List[Bool], mut D: List[List[Bool]]):
    D[v][d] = True
    for w in g.succ[v]:
        if not used[w]:
            used[w] = True
            _walk(g, w, d + 1, used, D)
            used[w] = False


def depth_sets(g: Graph) -> List[List[Bool]]:
    var n = len(g.succ)
    var D = List[List[Bool]]()
    for _ in range(n):
        D.append(List[Bool](length=n, fill=False))
    var used = List[Bool](length=n, fill=False)
    for s in g.starts:
        used[s] = True
        _walk(g, s, 0, used, D)
        used[s] = False
    return D^


def unfold(g: Graph, D: List[List[Bool]], kept: Bool) -> Graph:
    """The arrows ud -> w(d+1). With `kept` False their reverses are added."""
    var n = len(g.succ)
    var is_node = List[Bool](length=(n + 1) * n, fill=False)
    for u in range(n):
        for d in range(n):
            if D[u][d]:
                is_node[d * n + u] = True
                for w in g.succ[u]:
                    is_node[(d + 1) * n + w] = True

    # Number the nodes by depth, then by vertex: colex order on words.
    var out = Graph()
    out.succ = List[List[Int]]()
    out.words = List[List[Int]]()
    out.starts = List[Int]()
    var index = List[Int](length=(n + 1) * n, fill=-1)
    for d in range(n + 1):
        for v in range(n):
            if is_node[d * n + v]:
                var i = len(out.words)
                index[d * n + v] = i
                var word = g.words[v].copy()
                word.append(d)
                out.words.append(word^)
                out.succ.append([i])
                if d == 0:
                    out.starts.append(i)

    for u in range(n):
        for d in range(n):
            if D[u][d]:
                var a = index[d * n + u]
                for w in g.succ[u]:
                    var b = index[(d + 1) * n + w]
                    out.succ[a].append(b)
                    if not kept:
                        out.succ[b].append(a)
    return out^


def arrows(g: Graph) -> Int:
    """Arrows other than stays. Forgotten arrows are counted twice."""
    var total = 0
    for u in range(len(g.succ)):
        total += len(g.succ[u]) - 1
    return total


def sizes(kept: Bool, rootless: Bool, steps: Int) raises:
    var g = Graph()
    var counts = String("1")
    for _ in range(steps - 1):
        if rootless:
            g.starts = List[Int]()
            for v in range(len(g.succ)):
                g.starts.append(v)
        else:
            g.starts = [0]
        var D = depth_sets(g)
        var h = unfold(g, D, kept)
        counts += ", " + String(len(h.words))
        # Theorems A and B say what D is.
        if kept:
            for v in range(len(g.succ)):
                var last = g.words[v][len(g.words[v]) - 1]
                for d in range(len(g.succ)):
                    var want = d <= last if rootless else d == last
                    if D[v][d] != want:
                        raise Error("D is not the set that theorem predicts")
        # Rooted and kept: every arrow is also the birth arrow.
        if kept and not rootless:
            for a in range(len(h.words)):
                for b in h.succ[a]:
                    var j = 0
                    while a != b and h.words[a][j] == h.words[b][j]:
                        j += 1
                    if a != b and h.words[b][j] < h.words[a][j]:
                        raise Error("an arrow against its birth direction")
        g = h^
    var name = ("rootless" if rootless else "rooted") + (
        ", kept" if kept else ", forgotten"
    )
    print(name, "nodes:", counts)


def check_step(g: Graph, D: List[List[Bool]], h: Graph) raises:
    """The restated facts, on one rooted step with arrows forgotten."""
    var n = len(g.succ)
    var root = g.starts[0]

    # |E| is the sum over u of |D(u)| times the number of arrows out of u.
    var edges = 0
    for u in range(n):
        var size = 0
        for d in range(n):
            size += Int(D[u][d])
        edges += size * len(g.succ[u])
    if 2 * edges != arrows(h):
        raise Error("edge count")

    # |V| is the root node plus the sum over w of |1 + union of D(u), u -> w|.
    # Arrows are forgotten here, so the u with u -> w are succ[w].
    var nodes = 1
    for w in range(n):
        for d in range(n):
            var any = False
            for u in g.succ[w]:
                any = any or D[u][d]
            nodes += Int(any)
    if nodes != len(h.words):
        raise Error("node count")

    # Birth: after the common prefix, all letters differ by the same kind of
    # step, plus or minus 1. In particular the projection is a morphism.
    for a in range(len(h.words)):
        for b in h.succ[a]:
            if a == b:
                continue
            var j = 0
            while h.words[a][j] == h.words[b][j]:
                j += 1
            for i in range(j, len(h.words[a])):
                if abs(h.words[a][i] - h.words[b][i]) != 1:
                    raise Error("signature")

    # Copy: x -> x e(x), where e(x) = dist(r, x), keeps edges.
    var e = List[Int](length=n, fill=-1)
    e[root] = 0
    var queue = List[Int]()
    queue.append(root)
    var head = 0
    while head < len(queue):
        var v = queue[head]
        head += 1
        for w in g.succ[v]:
            if e[w] < 0:
                e[w] = e[v] + 1
                queue.append(w)
    var image = List[Int](length=n, fill=-1)
    for i in range(len(h.words)):
        var word = h.words[i].copy()
        var d = word.pop()
        for v in range(n):
            if g.words[v] == word and d == e[v]:
                image[v] = i
    for u in range(n):
        for w in g.succ[u]:
            if image[u] < 0 or image[w] < 0 or image[w] not in h.succ[image[u]]:
                raise Error("copy")


def all_histories(g: Graph, level: Int, last: Int, mut checked: Int) raises:
    """Every choice of roots, up to the step that builds G_last."""
    for r in range(len(g.succ)):
        var rooted = g.copy()
        rooted.starts = [r]
        var D = depth_sets(rooted)
        var h = unfold(rooted, D, False)
        check_step(rooted, D, h)
        checked += 1
        if level + 1 < last:
            all_histories(h, level + 1, last, checked)


def main() raises:
    sizes(True, False, 8)
    sizes(True, True, 8)
    sizes(False, False, 6)
    sizes(False, True, 4)

    var checked = 0
    all_histories(Graph(), 1, 5, checked)
    print("edge count, node count, signature and copy hold on", checked, "steps")

    var g = Graph()
    for _ in range(5):
        g.starts = [0]
        var D = depth_sets(g)
        var h = unfold(g, D, False)
        check_step(g, D, h)
        g = h^
    print("and on 0^w up to G6:", len(g.words), "nodes,", arrows(g) // 2, "edges")
