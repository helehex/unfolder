"""The ball about the root of an anchored history, as depth words.

A history word w in {0,1}^(k-1) picks each next root: 0 the origin, 1 the stay
leaf. Only the ball of radius R is built, so k runs far past the graphs that can
be built whole (docs/hardness/compute.md).
"""

struct Ball(Copyable, Movable):
    """The nodes within R of the root, as depth words."""

    var words: List[List[Int]]
    var adj: List[List[Int]]
    var root: Int

    def __init__(out self):
        """G1."""
        self.words = List[List[Int]]()
        self.words.append(List[Int](length=1, fill=0))
        self.adj = List[List[Int]]()
        self.adj.append(List[Int]())
        self.root = 0


def _paths(x: Ball, v: Int, d: Int, limit: Int, mut used: List[Bool], mut seen: List[Bool]):
    """seen[v * limit + d] is set when a path of length d < limit ends at v."""
    seen[v * limit + d] = True
    if d + 1 == limit:
        return
    for w in x.adj[v]:
        if not used[w]:
            used[w] = True
            _paths(x, w, d + 1, limit, used, seen)
            used[w] = False


def _node(
    x: Ball, w: Int, d: Int, radius: Int, mut index: List[Int], mut out: Ball,
) -> Int:
    """The number of the node (w, d), made on first use."""
    var k = w * (radius + 1) + d
    if index[k] < 0:
        index[k] = len(out.words)
        var word = x.words[w].copy()
        word.append(d)
        out.words.append(word^)
        out.adj.append(List[Int]())
    return index[k]


def unfold_near(x: Ball, radius: Int) -> Ball:
    """The ball of this radius about the origin of U(x, x.root), rooted there.

    Its paths are shorter than the radius, so they stay in the ball of x.
    """
    var n = len(x.words)
    var used = List[Bool](length=n, fill=False)
    var seen = List[Bool](length=n * radius, fill=False)
    used[x.root] = True
    _paths(x, x.root, 0, radius, used, seen)

    var index = List[Int](length=n * (radius + 1), fill=-1)
    var out = Ball()
    out.words = List[List[Int]]()
    out.adj = List[List[Int]]()

    out.root = _node(x, x.root, 0, radius, index, out)
    for u in range(n):
        for d in range(radius):
            if seen[u * radius + d]:
                var a = _node(x, u, d, radius, index, out)
                var b = _node(x, u, d + 1, radius, index, out)
                out.adj[a].append(b)
                out.adj[b].append(a)
                for w in x.adj[u]:
                    var c = _node(x, w, d + 1, radius, index, out)
                    out.adj[a].append(c)
                    out.adj[c].append(a)
    return out^


def around(x: Ball, root: Int, radius: Int) -> Ball:
    """The ball of this radius about `root`, inside x."""
    var far = List[Int](length=len(x.words), fill=-1)
    far[root] = 0
    var queue = List[Int]()
    queue.append(root)
    var at = 0
    while at < len(queue):
        var v = queue[at]
        at += 1
        if far[v] < radius:
            for w in x.adj[v]:
                if far[w] < 0:
                    far[w] = far[v] + 1
                    queue.append(w)
    var index = List[Int](length=len(x.words), fill=-1)
    for i in range(len(queue)):
        index[queue[i]] = i
    var out = Ball()
    out.words = List[List[Int]]()
    out.adj = List[List[Int]]()
    out.root = 0
    for v in queue:
        out.words.append(x.words[v].copy())
        var near = List[Int]()
        for w in x.adj[v]:
            if index[w] >= 0:
                near.append(index[w])
        out.adj.append(near^)
    return out^


def step(x: Ball, letter: Int, radius: Int) -> Ball:
    """The ball of the next graph about its root: the origin (0) or the stay leaf (1).

    The leaf is one edge from the origin, so it needs one radius less.
    """
    if letter == 0:
        return unfold_near(x, radius)
    var y = unfold_near(x, max(radius - 1, 1))
    var leaf = -1
    for i in range(len(y.words)):
        var w = y.words[i].copy()
        if w.pop() == 1 and w == x.words[x.root]:
            leaf = i
    return around(y, leaf, radius)


def key(word: List[Int]) -> String:
    var s = String()
    for a in word:
        s += chr(48 + a)
    return s


def word_of(code: Int, length: Int) -> List[Int]:
    var w = List[Int]()
    for i in range(length):
        w.append((code >> (length - 1 - i)) & 1)
    return w^


def code_of(w: List[Int]) -> Int:
    var c = 0
    for a in w:
        c = 2 * c + a
    return c


def distances(x: List[Int], w: List[Int]) -> List[Int]:
    """e_i, the distance in G_i from the root to the node's image there."""
    var out = List[Int]()
    out.append(0)
    var at_root = True
    for i in range(1, len(x)):
        var b = w[i - 1]
        at_root = at_root and x[i] == b
        out.append(0 if at_root else x[i] + b)
    return out^


def stutter(x: List[Int], w: List[Int], i: Int) -> Bool:
    """Column i repeats the column before: root at the origin, same distance."""
    var e = distances(x, w)
    return i >= 1 and w[i - 1] == 0 and e[i] == e[i - 1]


struct Level(Copyable, Movable):
    """The balls of every word of one length."""

    var balls: List[Ball]
    var index: List[Dict[String, Int]]

    def __init__(out self):
        self.balls = List[Ball]()
        self.index = List[Dict[String, Int]]()

    def add(mut self, var b: Ball):
        var at = Dict[String, Int]()
        for i in range(len(b.words)):
            at[key(b.words[i])] = i
        self.index.append(at^)
        self.balls.append(b^)


def levels(radius: Int, longest: Int) -> List[Level]:
    """out[n] holds the words of length n, that is the graphs G_(n+1)."""
    var out = List[Level]()
    var first = Level()
    first.add(Ball())
    out.append(first^)
    for n in range(1, longest + 1):
        var here = Level()
        for code in range(1 << n):
            here.add(step(out[n - 1].balls[code >> 1], code & 1, radius))
        out.append(here^)
    return out^
