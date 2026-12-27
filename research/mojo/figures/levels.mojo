"""The union of all walks that jump up (docs/higher-order.md, section 6).

A label is a list of times, such as [0, 2, 3]: each entry is the step at which
the walk reached that much of the label. A walk runs along its graph G without
repeating a node. When it would repeat w (stay on it, or step back to it), it
goes instead to [w, t], the root of U(G, w), t being its own step count. It
goes on there, and node (v, d) of U(G, w) is labelled [v, t + d]. Every arrow,
within a level or jumping up, takes one step of time.
"""

from unfolding.graph import Graph, unfold


def list_text(word: List[Int]) -> String:
    """A label as a list: [0, 2, 3]."""
    var out = String("[")
    for i in range(len(word)):
        out += String(", " if i > 0 else "", word[i])
    return out + "]"


struct Level(Copyable, Movable):
    var words: List[List[Int]]
    var index: Dict[String, Int]
    var tail: List[Int]
    """Arrows within the level, tail[e] -> head[e]."""
    var head: List[Int]
    var from_: List[Int]
    """Jumps out of the level: node from_[e] here -> node to[e] one level up."""
    var to: List[Int]
    var seen: Dict[String, Bool]

    def __init__(out self):
        self.words = List[List[Int]]()
        self.index = Dict[String, Int]()
        self.tail = List[Int]()
        self.head = List[Int]()
        self.from_ = List[Int]()
        self.to = List[Int]()
        self.seen = Dict[String, Bool]()

    def size(self) -> Int:
        return len(self.words)

    def node(mut self, word: List[Int]) raises -> Int:
        var key = list_text(word)
        if key not in self.index:
            self.index[key] = len(self.words)
            self.words.append(word.copy())
        return self.index[key]

    def find(self, word: List[Int]) raises -> Int:
        return self.index[list_text(word)]

    def arrow(mut self, a: Int, b: Int) raises:
        var key = String("a", a, " ", b)
        if key not in self.seen:
            self.seen[key] = True
            self.tail.append(a)
            self.head.append(b)

    def jump(mut self, a: Int, b: Int) raises:
        var key = String("j", a, " ", b)
        if key not in self.seen:
            self.seen[key] = True
            self.from_.append(a)
            self.to.append(b)


def _paths(
    g: Graph, u: Int, mut path: List[Int], mut jumps: List[Int]
):
    """All paths onward from u. `jumps` collects pairs (end, repeated node)."""
    jumps.append(u)
    jumps.append(u)  # a stay
    for w in g.adj[u]:
        if w in path:
            jumps.append(u)
            jumps.append(w)
        else:
            path.append(w)
            _paths(g, w, path, jumps)
            _ = path.pop()


def _walk(
    mut levels: List[Level], k: Int, g: Graph, words: List[List[Int]], root: Int,
    mut done: Dict[String, Bool],
) raises:
    """Level k + 1: every walk in the graph g with these labels, from root."""
    var here = List[Int]()
    for word in words:
        here.append(levels[k].node(word))
    for a in range(g.size()):
        for b in g.adj[a]:
            if words[a][k] + 1 == words[b][k]:
                levels[k].arrow(here[a], here[b])
    if k + 1 == len(levels):
        return
    var path: List[Int] = [root]
    var jumps = List[Int]()
    _paths(g, root, path, jumps)
    var roots = Dict[String, Bool]()
    for i in range(0, len(jumps), 2):
        var u = jumps[i]
        var w = jumps[i + 1]
        # the walk is at u, so its time is u's last entry
        var t = words[u][k] + 1
        var target = words[w].copy()
        target.append(t)
        levels[k].jump(here[u], levels[k + 1].node(target))
        var key = String(w, " ", t)
        if key in roots:
            continue
        roots[key] = True
        var up = unfold(g, w)
        var next = List[List[Int]]()
        for x in range(len(up.depth)):
            var word = words[up.vertex[x]].copy()
            word.append(t + up.depth[x])
            next.append(word^)
        var graph = up.graph.copy()
        var seen = String(k + 1)
        for x in range(graph.size()):
            seen += list_text(next[x])
            for y in graph.adj[x]:
                seen += String(" ", y)
        if seen not in done:
            done[seen] = True
            _walk(levels, k + 1, graph, next, 0, done)


def jump_union(depth: Int) raises -> List[Level]:
    """Levels 1 .. depth, merged by label."""
    var levels = List[Level]()
    for _ in range(depth):
        levels.append(Level())
    var done = Dict[String, Bool]()
    var words: List[List[Int]] = [[0]]
    _walk(levels, 0, Graph(1), words, 0, done)
    return levels^
