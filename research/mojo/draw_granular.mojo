"""The first two graphs of the higher-order rule (docs/walks/higher-order.md, section 3).

    mojo run -I mojo -I experiments mojo/draw_granular.mojo
"""

from figures.scene import Scene, INK, BLUE
from figures.render import save
from unfolding.repeats import unfold, Adj
from granular import higher, Union


struct Layout(Movable):
    var x: List[Float64]
    var seen: List[Bool]
    var next: Float64

    def __init__(out self, n: Int):
        self.x = List[Float64](length=n, fill=0.0)
        self.seen = List[Bool](length=n, fill=False)
        self.next = 0.0

    def place(mut self, h: Union, a: Int):
        """Leaves side by side, a parent above the middle of its children."""
        self.seen[a] = True
        var mine = List[Int]()
        for b in h.adj[a]:
            if not self.seen[b] and h.step[b] == h.step[a] + 1:
                self.seen[b] = True
                mine.append(b)
        for b in mine:
            self.place(h, b)
        if len(mine) == 0:
            self.x[a] = self.next
            self.next += 1.0
        else:
            self.x[a] = (self.x[mine[0]] + self.x[mine[len(mine) - 1]]) / 2


def panel(
    mut s: Scene, h: Union, names: List[String], left: Float64, top: Float64,
    wide: Float64, tall: Float64,
) raises:
    var place = Layout(len(h.adj))
    place.place(h, 0)
    for a in range(len(h.adj)):
        if not place.seen[a]:
            raise Error("a node with no parent one step before")
    var x = List[Float64]()
    var y = List[Float64]()
    for a in range(len(h.adj)):
        x.append(left + wide * place.x[a])
        y.append(top + tall * Float64(h.step[a]))
    for a in range(len(h.adj)):
        for b in h.adj[a]:
            var below = h.name[a] < 0
            var other = h.name[b] < 0
            # arrows point into the higher level, else along the walk
            if (below and not other) or (below == other and h.step[b] > h.step[a]):
                s.edge(x[a], y[a], x[b], y[b], 4, BLUE if below != other else INK, 0.9, 5.0)
    for a in range(len(h.adj)):
        s.circle(x[a], y[a], 4, BLUE if h.name[a] < 0 else INK, 2.4 if a == 0 else 1.1)
        s.text(x[a] + 6, y[a] - 4, names[a], 7, BLUE if h.name[a] < 0 else INK, "start")


def main() raises:
    var point: Adj = [List[Int]()]
    var two = higher(point)
    var first = List[String]()
    for a in range(len(two.adj)):
        var word = String("0") if two.name[a] < 0 else String("0", two.name[a])
        first.append(String("(", word, ")", two.step[a]))
    var up = unfold(two.adj, 0, 1)
    var three = higher(two.adj)
    var second = List[String]()
    for a in range(len(three.adj)):
        var x = three.name[a]
        var word = first[-1 - x] if x < 0 else String(first[up.vertex[x]], "·", up.depth[x])
        second.append(String("(", word, ")", three.step[a]))

    var s = Scene()
    s.text(20, 22, "The higher-order rule, two steps from a point", 16, INK, "start", True)
    s.text(20, 48, "one step: two walks", 12, INK, "start")
    panel(s, two, first, 60, 74, 70, 42)
    s.text(20, 270, "two steps: the same rule on that graph (40 nodes)", 12, INK, "start")
    panel(s, three, second, 40, 300, 46, 56)
    var deep = 0
    var widest = Layout(len(three.adj))
    widest.place(three, 0)
    for a in range(len(three.adj)):
        deep = max(deep, three.step[a])
    var foot = 300 + 56 * Float64(deep) + 34
    s.text(20, foot, "blue: a name from the level before, reached by stepping down", 12, BLUE, "start")
    s.text(20, foot + 18, "( )n: n steps of a walk across levels.   ·d: depth in an ordinary unfolding.", 12, INK, "start")
    save(s, "figures/higher/granular.svg", Int(80 + 46 * widest.next), Int(foot + 30))
