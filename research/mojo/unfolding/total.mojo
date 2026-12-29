"""The total unfolding of a single vertex (docs/rule/total-unfolding.md): every walk
that jumps one graph further instead of repeating, merged by label. Its labels
are the standard node labels.

A label is a list of times, such as [2, 3]; the root is []: each entry is the move at which
the walk reached that much of the label. The walks are lazy.mojo's. Merged, they are the
edges of every history's graphs and the jumps, which is how they are built here: a jump
from u starts U(G, u), and its node (v, d) is labelled [v, t + d], t one more than the last
entry of u. Every arrow, within a level or jumping up, takes one step of time.

`total_under` builds the same for any repeat rule (repeats.mojo), and also with the clock
reset at each jump: node (v, d) is then labelled [v, d], whatever root it was unfolded from.
"""

from unfolding.repeats import Adj, Rule, Runs, unfold_under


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


def _walk[R: Rule](
    mut levels: List[Level], k: Int, g: Adj, words: List[List[Int]], rule: R, keep: Bool,
    mut done: Dict[String, Bool],
) raises:
    """Level k + 1: every walk in the graph g with these labels, from root."""
    var here = List[Int]()
    for word in words:
        here.append(levels[k].node(word))
    for a in range(len(g)):
        for b in g[a]:
            if time(words[a]) + 1 == time(words[b]):
                levels[k].arrow(here[a], here[b])
    if k + 1 == len(levels):
        return
    # a path reaches every node of a connected graph, and a stay is a walk too
    for u in range(len(g)):
        # the walk is at u, so its time is u's last entry
        var t = time(words[u]) + 1 if keep else 0
        var target = words[u].copy()
        target.append(t)
        levels[k].jump(here[u], levels[k + 1].node(target))
        var up = unfold_under(g, u, rule)
        var next = List[List[Int]]()
        for x in range(len(up.depth)):
            var word = words[up.vertex[x]].copy()
            word.append(t + up.depth[x])
            next.append(word^)
        var seen = String(k + 1)
        for x in range(len(up.graph)):
            seen += list_text(next[x])
            for y in up.graph[x]:
                seen += String(" ", y)
        if seen not in done:
            done[seen] = True
            _walk(levels, k + 1, up.graph, next, rule.over(g, up.graph, up.vertex, up.depth), keep, done)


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


def total_under[R: Rule](depth: Int, rule: R, keep: Bool = True) raises -> List[Level]:
    """Labels of length 0 .. depth - 1 of the total unfolding under `rule`, merged by
    label. `keep` is the standard clock; without it each jump starts again at 0."""
    var levels = List[Level]()
    for _ in range(depth):
        levels.append(Level())
    var done = Dict[String, Bool]()
    var words: List[List[Int]] = [List[Int]()]
    _walk(levels, 0, [List[Int]()], words, rule, keep, done)
    return levels^


def total_unfolding(depth: Int) raises -> List[Level]:
    """The total unfolding proper: the standard rule, no vertex twice."""
    return total_under(depth, Runs(1))
