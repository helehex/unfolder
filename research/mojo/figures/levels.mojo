"""The union of all walks that jump up a level (docs/higher-order.md, section 6).

A node is named by its list of depths, such as [0, 1, 0]; its level is the
length of the list. A walk runs along the graph of its level without repeating
a node, and jumps from x to [x, 0], the root of U(G, x), in place of a repeat.
So level k of the union is the union of G<history> over every history, and each
node has one jump.
"""

from figures.history import Step, next_step


def list_text(word: List[Int]) -> String:
    """A label as a list of depths: [0, 1, 0]. Safe for depths past 9."""
    var out = String("[")
    for i in range(len(word)):
        out += String(", " if i > 0 else "", word[i])
    return out + "]"


struct Level(Copyable, Movable):
    var words: List[List[Int]]
    var index: Dict[String, Int]
    var tail: List[Int]
    """Birth arrows within the level, tail[e] -> head[e]."""
    var head: List[Int]

    def __init__(out self):
        self.words = List[List[Int]]()
        self.index = Dict[String, Int]()
        self.tail = List[Int]()
        self.head = List[Int]()

    def size(self) -> Int:
        return len(self.words)

    def find(self, word: List[Int]) raises -> Int:
        return self.index[list_text(word)]

    def add(mut self, g: Step) raises:
        """Merge a graph into the level, by label."""
        var at = List[Int]()
        for word in g.words:
            var key = list_text(word)
            if key not in self.index:
                self.index[key] = len(self.words)
                self.words.append(word.copy())
            at.append(self.index[key])
        for e in range(len(g.tail)):
            var a = at[g.tail[e]]
            var b = at[g.head[e]]
            var new = True
            for f in range(len(self.tail)):
                if self.tail[f] == a and self.head[f] == b:
                    new = False
            if new:
                self.tail.append(a)
                self.head.append(b)


def _collect(mut levels: List[Level], g: Step, k: Int) raises:
    levels[k].add(g)
    if k + 1 < len(levels):
        for root in range(g.size()):
            _collect(levels, next_step(g, root), k + 1)


def jump_union(depth: Int) raises -> List[Level]:
    """Levels 1 .. depth. Their sizes are 1, 2, 6, 30, 278; past 5 is too big."""
    var levels = List[Level]()
    for _ in range(depth):
        levels.append(Level())
    _collect(levels, Step(), 0)
    return levels^
