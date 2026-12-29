"""Where the graphs of a `Causal` go, unmerged: across is the vertex of the
graph before, down is causal time, and each graph has its own band."""

from figures.scene import Scene, INK
from unfolding.causal import Causal

comptime TOP = 110.0


def root_time(q: Causal, g: Int) -> Int:
    return q.graphs[q.parent[g]].time(q.root[g]) + 1


def order(q: Causal, g: Int, mut out: List[Int]):
    """Appends g, then what was unfolded from it, the latest root nearest: a jump then
    passes above every graph between its two ends."""
    out.append(g)
    var kids = List[Int]()
    for c in range(len(q.graphs)):
        if q.parent[c] == g:
            var at = len(kids)
            while at > 0 and root_time(q, kids[at - 1]) < root_time(q, c):
                at -= 1
            kids.insert(at, c)
    for c in kids:
        order(q, c, out)


struct Layout(Movable):
    var left: List[Float64]
    """The x of column 0 of each graph."""
    var width: Float64
    var bottom: Float64
    var slot: Float64
    """The distance between columns."""
    var tick: Float64
    """The distance between times."""

    def __init__(out self, q: Causal, slot: Float64, tick: Float64):
        self.slot = slot
        self.tick = tick
        var across = List[Int]()
        order(q, 0, across)
        self.left = List[Float64](length=len(q.graphs), fill=0.0)
        var x = 90.0
        var last = 0
        for g in across:
            self.left[g] = x
            x += slot * Float64(q.graphs[g].width()) + 22
            for v in range(q.graphs[g].size()):
                last = max(last, q.graphs[g].time(v))
        self.width = x
        self.bottom = TOP + tick * Float64(last)

    def x(self, q: Causal, g: Int, v: Int) -> Float64:
        return self.left[g] + self.slot * Float64(q.graphs[g].column[v])

    def y(self, q: Causal, g: Int, v: Int) -> Float64:
        return TOP + self.tick * Float64(q.graphs[g].time(v))

    def times(self, mut s: Scene, title: String):
        """The title and a faint line for each time."""
        s.text(20, 28, title, 17, INK, "start", True)
        for t in range(Int((self.bottom - TOP) / self.tick) + 1):
            var y = TOP + self.tick * Float64(t)
            s.line(52, y, self.width - 20, y, INK, 0.6, "1 5", 0.3)
            s.text(14, y + 4, "t = " + String(t), 12, INK, "start")

    def head(self, mut s: Scene, q: Causal, g: Int, text: String, color: String):
        """Text above and right of the root of graph g, clear of the jump into it."""
        var x = self.left[g]
        var y = TOP
        for v in range(q.graphs[g].size()):
            if q.graphs[g].depth[v] == 0:
                x = self.x(q, g, v)
                y = self.y(q, g, v)
        s.text(x + 14, y - 34, text, 14, color, "start", True)
