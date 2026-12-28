"""The total unfolding of a single vertex (docs/total-unfolding.md): every walk
that jumps one graph further instead of repeating, merged by label. Its labels
are the standard node labels.

A label is a list of times, such as [2, 3]; the root is []: each entry is the step at which
the walk reached that much of the label. A walk runs along its graph G without
repeating a node. When it would repeat one (stay, or step back), it jumps from
the node u where it stands to [u, t], the root of U(G, u), t being one more
than the last entry of u. It goes on there, and node (v, d) of U(G, u) is labelled [v, t + d]. Every arrow,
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


def _walk(
    mut levels: List[Level], k: Int, g: Graph, words: List[List[Int]], 
    mut done: Dict[String, Bool],
) raises:
    """Level k + 1: every walk in the graph g with these labels, from root."""
    var here = List[Int]()
    for word in words:
        here.append(levels[k].node(word))
    for a in range(g.size()):
        for b in g.adj[a]:
            if time(words[a]) + 1 == time(words[b]):
                levels[k].arrow(here[a], here[b])
    if k + 1 == len(levels):
        return
    # a path reaches every node of a connected graph, and a stay is a repeat
    for u in range(g.size()):
        # the walk is at u, so its time is u's last entry
        var t = time(words[u]) + 1
        var target = words[u].copy()
        target.append(t)
        levels[k].jump(here[u], levels[k + 1].node(target))
        var up = unfold(g, u)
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
            _walk(levels, k + 1, graph, next, done)


def time(word: List[Int]) -> Int:
    """A label's last entry; the empty label, the root, is at time 0."""
    return word[len(word) - 1] if len(word) else 0


#                   .-.  .--.  .-.
#               .-. \  \ |  | /  / .-.
#               \  '.\  \|  |/  /.'  /
#            .--.'.   .:::::::.   .'.--.
#            '.__ '. ::o:o:o:o:: .' __.'
#             ___'-.:o:o:o:o:o:o:.-'___
#            (___   :o:o:o@o:o:o:   ___)
#                .-':o:o:o:o:o:o:'-.
#             .-' .' ::o:o:o:o:: '. '-.
#             '--' .' ':::::::' '. '--'
#                 /  / |  | \  \
#                '--'  |  |  '--'
#                      '--'
#                       ||
#              .-.      ||      .-.
#              '. '-.   ||   .-' .'
#                '-._'-.||.-'_.-'
#                    '--||--'
#                       ||
#                       o
#
# One vertex, one rule. We are free to choose the axiom, not what follows
# from it, and it still leaves open where to unfold next.
# Space seeds time: every vertex is a place for a walk to start its clock.
# Time grows space: the walks' steps become the vertices of the next graph.
# Nobody drew the petals.


def birth_node(a: List[Int], b: List[Int]) -> List[Int]:
    """The birth node of the edge or jump between labels a and b: the longest
    prefix they share, the node whose stay made the edge. For a jump it is the
    node left. A node whose label has n entries is in G_(n+1)."""
    var out = List[Int]()
    for i in range(min(len(a), len(b))):
        if a[i] != b[i]:
            break
        out.append(a[i])
    return out^


def total_unfolding(depth: Int) raises -> List[Level]:
    """Labels of length 0 .. depth - 1, merged by label."""
    var levels = List[Level]()
    for _ in range(depth):
        levels.append(Level())
    var done = Dict[String, Bool]()
    var words: List[List[Int]] = [List[Int]()]
    _walk(levels, 0, Graph(1), words, done)
    return levels^
