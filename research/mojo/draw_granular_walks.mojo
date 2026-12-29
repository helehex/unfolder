"""The higher-order rule walk by walk (docs/walks/higher-order.md, section 5).

    mojo run -I mojo -I experiments mojo/draw_granular_walks.mojo

Builds H(G) a second time, as a plain union of written-out walks, checks it
against experiments/granular.mojo and checks that U(G) sits inside it.
"""

from figures.scene import Scene, INK, BLUE, ORANGE
from figures.render import save
from unfolding.repeats import unfold, Adj
from granular import higher


struct Walks(Movable):
    """A union of walks; a node is a (name, step), written "(name)step"."""

    var words: List[String]
    var step: List[Int]
    var below: List[Bool]
    var id: Dict[String, Int]
    var edges: List[Int]  # flat pairs a, b
    var walks: List[List[Int]]

    def __init__(out self):
        self.words = List[String]()
        self.step = List[Int]()
        self.below = List[Bool]()
        self.id = Dict[String, Int]()
        self.edges = List[Int]()
        self.walks = List[List[Int]]()

    def node(mut self, name: String, step: Int, below: Bool) raises -> Int:
        var word = String("(", name, ")", step)
        if word not in self.id:
            self.id[word] = len(self.words)
            self.words.append(word)
            self.step.append(step)
            self.below.append(below)
        return self.id[word]

    def add(mut self, walk: List[Int]):
        self.walks.append(walk.copy())
        for i in range(len(walk) - 1):
            var a = walk[i]
            var b = walk[i + 1]
            var new = True
            for k in range(0, len(self.edges), 2):
                if self.edges[k] == a and self.edges[k + 1] == b:
                    new = False
            if new:
                self.edges.append(a)
                self.edges.append(b)


struct Input(Movable):
    var below: List[String]  # names of the nodes of G
    var above: List[String]  # names of the nodes of U(G)
    var under: List[Int]
    var depth: List[Int]
    var up: Adj
    var low: Adj

    def __init__(out self, g: Adj, names: List[String]) raises:
        var u = unfold(g, 0, 1)
        self.below = names.copy()
        self.above = List[String]()
        for i in range(len(u.vertex)):
            self.above.append(String(names[u.vertex[i]], "·", u.depth[i]))
        self.under = u.vertex.copy()
        self.depth = u.depth.copy()
        self.up = u.graph.copy()
        self.low = g.copy()


def extend(
    mut w: Walks, g: Input, mut walk: List[Int], mut path: List[Int], lassos: Bool,
    on: Bool = False,
) raises:
    var x = path[len(path) - 1]
    var n = len(path)  # steps so far: one up, then the path
    walk.append(w.node(g.below[g.under[x]], n + 1, True))
    if on and g.under[x] != 0:  # a new node below: carry on there
        var low: List[Int] = [0, g.under[x]]
        carry(w, g, walk, low, n + 1)
    else:
        w.add(walk)  # stepped down: the walk ends
    _ = walk.pop()
    var next = g.up[x].copy()
    if lassos:
        next.append(x)  # a stay
    var done = List[Int]()
    for y in next:
        if y in done:
            continue
        done.append(y)
        if y not in path:
            walk.append(w.node(g.above[y], n + 1, False))
            path.append(y)
            extend(w, g, walk, path, lassos, on)
            _ = path.pop()
            _ = walk.pop()
        elif lassos:
            walk.append(w.node(g.above[y], n + 1, False))
            w.add(walk)
            _ = walk.pop()


def carry(mut w: Walks, g: Input, mut walk: List[Int], mut path: List[Int], n: Int) raises:
    """The walk is below, on the path `path`, after n steps."""
    w.add(walk)
    for y in g.low[path[len(path) - 1]]:
        if y not in path:
            walk.append(w.node(g.below[y], n + 1, True))
            path.append(y)
            carry(w, g, walk, path, n + 1)
            _ = path.pop()
            _ = walk.pop()


def merge_walks(g: Input, lassos: Bool, stay_below: Bool, on: Bool = False) raises -> Walks:
    var w = Walks()
    var walk: List[Int] = [w.node(g.below[0], 0, True)]
    if stay_below:
        walk.append(w.node(g.below[0], 1, True))
        w.add(walk)
        _ = walk.pop()
    walk.append(w.node(g.above[0], 1, False))
    var path: List[Int] = [0]
    extend(w, g, walk, path, lassos, on)
    return w^


def check(g: Adj, names: List[String]) raises:
    var input = Input(g, names)
    var w = merge_walks(input, False, False)
    var h = higher(g)
    var edges = 0
    for row in h.adj:
        edges += len(row)
    if len(w.words) != len(h.adj) or len(w.edges) != edges:
        raise Error("the two constructions differ")
    # U(G) inside H: send v·d to (v·d)(d+1)
    for a in range(len(input.up)):
        for b in input.up[a]:
            if input.depth[b] != input.depth[a] + 1:
                continue
            var i = w.id[String("(", input.above[a], ")", input.depth[a] + 1)]
            var j = w.id[String("(", input.above[b], ")", input.depth[b] + 1)]
            var found = False
            for k in range(0, len(w.edges), 2):
                if w.edges[k] == i and w.edges[k + 1] == j:
                    found = True
            if not found:
                raise Error("an edge of U(G) is missing")
    print("agree:", len(g), "->", len(h.adj), "nodes,", edges // 2, "edges")


def graph(
    mut s: Scene, w: Walks, left: Float64, top: Float64, wide: Float64, tall: Float64
) raises -> Float64:
    """The union, one column per step. Returns the y of its lowest node."""
    var y = List[Float64](length=len(w.words), fill=-1.0)
    var next = 0.0
    # walks in the order found: a new node takes the next free row
    for walk in w.walks:
        var fresh = False
        for a in walk:
            if y[a] < 0:
                y[a] = next
                fresh = True
        if fresh:
            next += 1.0
    var low = 0.0
    for a in range(len(y)):
        low = max(low, y[a])
        y[a] = top + tall * y[a]
    for k in range(0, len(w.edges), 2):
        var a = w.edges[k]
        var b = w.edges[k + 1]
        var x1 = left + wide * Float64(w.step[a])
        var x2 = left + wide * Float64(w.step[b])
        # arrows point into the higher level, else along the walk
        if w.below[b] and not w.below[a]:
            s.edge(x2, y[b], x1, y[a], 5, BLUE, 1.0, 6.0)
        else:
            s.edge(x1, y[a], x2, y[b], 5, BLUE if w.below[a] != w.below[b] else INK, 1.0, 6.0)
    for a in range(len(w.words)):
        var x = left + wide * Float64(w.step[a])
        var color = BLUE if w.below[a] else INK
        var goes_on = w.below[a]
        for walk in w.walks:
            for i in range(len(walk) - 1):
                if walk[i] == a:
                    goes_on = True
        s.circle(x, y[a], 5, color, 2.6 if a == 0 else 1.1, "", not goes_on)
        s.text(x, y[a] - 9 if w.below[a] else y[a] + 16, w.words[a], 9, color)
    return top + tall * low


def main() raises:
    var point: Adj = [List[Int]()]
    var edge = unfold(point, 0, 1).graph.copy()
    var one: List[String] = ["0"]
    var two: List[String] = ["00", "01"]
    check(point, one)
    check(edge, two)
    var tree = higher(point).adj.copy()
    var five: List[String] = ["a", "b", "c", "d", "e"]
    check(tree, five)
    for big in [False, True]:
        var input = Input(tree if big else edge, five if big else two)
        print(
            "carry on below:", len(input.below), "->",
            len(merge_walks(input, False, False).words),
            "against", len(merge_walks(input, False, False, True).words),
        )

    # figure 1: every walk on the edge, then their union
    var input = Input(edge, two)
    var w = merge_walks(input, False, False)
    var s = Scene()
    s.text(20, 22, "One higher-order step on the edge between 00 and 01", 16, INK, "start", True)
    s.text(20, 46, "up from 00, along a path of the unfolding, down once", 12, INK, "start")
    var wide = 100.0
    for n in range(5):
        s.text(60 + wide * Float64(n), 68, String("step ", n), 10)
    var y = 100.0
    for walk in w.walks:
        for i in range(len(walk)):
            var a = walk[i]
            var x = 60 + wide * Float64(w.step[a])
            var color = BLUE if w.below[a] else INK
            s.circle(x, y, 5, color, 1.1)
            s.text(x, y - 9, w.words[a], 9, color)
            if i + 1 < len(walk):
                var last = i + 2 == len(walk)
                var x2 = x + wide
                if last:
                    s.edge(x2, y, x, y, 5, BLUE, 1.0, 6.0)
                else:
                    s.edge(x, y, x2, y, 5, BLUE if i == 0 else INK, 1.0, 6.0)
        y += 34
    s.text(20, y + 14, "their union: equal (name)step is one node", 12, INK, "start")
    var low = graph(s, w, 60, y + 46, wide, 44)
    s.text(20, low + 34, "black: a node of the unfolding (above). blue: a node of the input (below).", 11, INK, "start")
    s.text(20, low + 52, "arrows point into the higher level, else along the walk.", 11, INK, "start")
    save(s, "figures/higher/granular_walks.svg", 500, Int(low + 68))

    # figure 2: the choices behind the reading, on a point
    var p = Input(point, one)
    var c = Scene()
    c.text(20, 22, "Which walks count? Three readings, from a point", 16, INK, "start", True)
    var titles: List[String] = [
        "A. paths above, one step down (the rule used here)",
        "B. also lassos above: stays and returns, which end the walk",
        "C. also a stay below before going up",
    ]
    var top = 52.0
    for k in range(3):
        var v = merge_walks(p, k == 1, k == 2)
        c.text(20, top, String(titles[k], ": ", len(v.words), " nodes"), 12, INK, "start")
        top = graph(c, v, 60, top + 32, 100, 40) + 36
        print("reading", k, len(v.words))
    c.dead_key(20, top, "dead: only a lasso above ends there", 11)
    top += 18
    save(c, "figures/higher/granular_choices.svg", 500, Int(top))
