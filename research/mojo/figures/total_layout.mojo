"""Where the nodes of the total unfolding go: down is time, one group of columns
per label length, and in a group one column for each node of the level before, in
its reading order (by time, then column)."""

from figures.scene import Scene, INK, BLUE, GREEN, ORANGE, PURPLE
from figures.render import save
from unfolding.total import Level, birth_node, list_text, time

comptime WIDE = 38.0
"""Between the columns of `by_column`."""


def born_back(a: List[Int], b: List[Int]) -> Bool:
    """The first entry that differs goes down from a to b."""
    for i in range(min(len(a), len(b))):
        if a[i] != b[i]:
            return b[i] < a[i]
    return False


@fieldwise_init
struct Layout(Movable):
    var x: List[List[Float64]]
    """`x[k][a]`: where node a of level k goes."""
    var heads: List[Float64]
    """The middle of each level."""
    var end: Float64
    """Where a further level would start."""


def layout(levels: List[Level], depth: Int, left: Float64, wide: Float64, gap: Float64) raises -> Layout:
    """The first `depth` levels, `wide` between columns, `gap` between the levels."""
    var x = List[List[Float64]]()
    var order = List[List[Int]]()  # place in reading order
    var heads = List[Float64]()
    var at = left
    for k in range(depth):
        ref level = levels[k]
        var col = List[Int]()
        var columns = 1
        for w in level.words:
            if k == 0:
                col.append(0)
                continue
            var prefix = w.copy()
            _ = prefix.pop()
            col.append(order[k - 1][levels[k - 1].find(prefix)])
            columns = levels[k - 1].size()
        var rank = List[Int]()
        var xs = List[Float64]()
        for a in range(level.size()):
            var t = time(level.words[a])
            var before = 0
            for b in range(level.size()):
                var s = time(level.words[b])
                if s < t or (s == t and col[b] < col[a]):
                    before += 1
            rank.append(before)
            xs.append(at + wide * Float64(col[a]))
        order.append(rank^)
        x.append(xs^)
        heads.append(at + wide * Float64(columns - 1) / 2)
        at += wide * Float64(columns - 1) + gap
    return Layout(x^, heads^, at)


def span(order: List[Int], weight: List[List[Int]]) -> Int:
    """The total number of columns the arrows cross, with column order[i] i-th."""
    var total = 0
    for i in range(len(order)):
        for j in range(i + 1, len(order)):
            total += (j - i) * weight[order[i]][order[j]]
    return total


def span_order(weight: List[List[Int]]) -> List[Int]:
    """An order of the columns with a short total span, `weight[a][b]` arrows
    joining columns a and b: from the given order, move one column at a time to
    wherever it helps, until none does."""
    var order = List[Int]()
    for i in range(len(weight)):
        order.append(i)
    var best = span(order, weight)
    var moved = True
    while moved:
        moved = False
        for c in range(len(order)):
            for to in range(len(order)):
                var next = order.copy()
                var at = 0
                while next[at] != c:
                    at += 1
                _ = next.pop(at)
                next.insert(to, c)
                var cost = span(next, weight)
                if cost < best:
                    best = cost
                    order = next^
                    moved = True
    return order^


@fieldwise_init
struct Columns(Movable):
    """The merged total unfolding with every name left to the column heads. A node
    is at (the node of the level before that its label extends, its time): the
    first names its column, and the jump from there lands on the column's first
    node. Each group of columns is ordered for short arrows."""

    var x: List[List[Float64]]
    """`x[k][a]`: where node a of level k goes."""
    var y: List[List[Float64]]
    var heads: List[Float64]
    """Where each column is, left to right."""
    var names: List[String]
    var middle: List[Float64]
    """The middle of each level."""
    var width: Float64
    var foot: Float64
    """Where the notes under the drawing start."""

    def frame(self, mut s: Scene, title: String, palette: List[String], axis: String = "t = ") raises:
        """The title, the times and the column heads."""
        s.text(20, 28, title, 18, INK, "start", True)
        var t = 0
        while TOP + TALL * Float64(t) < self.foot - 40:
            var at = TOP + TALL * Float64(t)
            s.line(52, at, self.width - 30, at, INK, 0.4, "1 5", 0.3)
            s.text(16, at + 4, String(axis, t), 11, INK, "start")
            t += 1
        for k in range(len(self.middle)):
            s.text(self.middle[k], 56, String("G", k + 1), 15, palette[k], "middle", True)
        for i in range(len(self.heads)):
            # in two rows, so that neighbouring names do not run together
            s.text(self.heads[i], 74 + 12 * Float64(i % 2), self.names[i], 8, INK, "middle")


comptime TOP = 108.0
comptime TALL = 88.0


def by_column(levels: List[Level], depth: Int) raises -> Columns:
    var y = List[List[Float64]]()
    var x = List[List[Float64]]()
    var heads = List[Float64]()
    var names = List[String]()
    var middle = List[Float64]()
    var at = 70.0
    var deepest = 0
    for k in range(depth):
        ref level = levels[k]
        var above = 1 if k == 0 else levels[k - 1].size()
        var column = List[Int]()  # of each node: a node of the level before
        for w in level.words:
            var prefix = w.copy()
            if k:
                _ = prefix.pop()
            column.append(levels[k - 1].find(prefix) if k else 0)
        var weight = List[List[Int]]()
        for _ in range(above):
            weight.append(List[Int](length=above, fill=0))
        for e in range(len(level.tail)):
            var a = column[level.tail[e]]
            var b = column[level.head[e]]
            weight[a][b] += 1
            weight[b][a] += 1
        var order = span_order(weight)
        var place = List[Float64](length=above, fill=0.0)
        for i in range(above):
            place[order[i]] = at + WIDE * Float64(i)
            heads.append(place[order[i]])
            names.append(list_text(levels[k - 1].words[order[i]]).replace(" ", "") if k else String(""))
        var xs = List[Float64]()
        var ys = List[Float64]()
        for a in range(level.size()):
            deepest = max(deepest, time(level.words[a]))
            xs.append(place[column[a]])
            ys.append(TOP + TALL * Float64(time(level.words[a])))
        x.append(xs^)
        y.append(ys^)
        middle.append(at + WIDE * Float64(above - 1) / 2)
        at += WIDE * Float64(above - 1) + 70
    return Columns(x^, y^, heads^, names^, middle^, max(at - 10, 760.0), TOP + TALL * Float64(deepest) + 44)


def draw_columns(
    levels: List[Level], depth: Int, title: String, notes: List[String], path: String,
    axis: String = "t = ", named: Bool = False,
) raises:
    """The first `depth` levels of a merged total unfolding by column, arrows
    coloured by the G_k of their birth node. `named` labels every node."""
    var palette: List[String] = [INK, BLUE, GREEN, ORANGE, PURPLE]
    var place = by_column(levels, depth)
    var s = Scene()
    place.frame(s, title, palette, axis)
    for k in range(depth):
        ref level = levels[k]
        for e in range(len(level.tail)):
            var a = level.tail[e]
            var b = level.head[e]
            var born = birth_node(level.words[a], level.words[b])
            if born_back(level.words[a], level.words[b]):
                a, b = b, a
            # long arrows cross many columns: fainter, so the near ones can be followed
            var far = abs(place.x[k][b] - place.x[k][a]) > 3.5 * WIDE
            s.edge(place.x[k][a], place.y[k][a], place.x[k][b], place.y[k][b], 3, palette[len(born)], 0.7 if far else 1.0, 5.0, opacity=0.4 if far else 1.0)
    for k in range(depth):
        for a in range(levels[k].size()):
            s.circle(place.x[k][a], place.y[k][a], 3, palette[k], 1.3)
            if named:
                s.text(place.x[k][a] + 5, place.y[k][a] - 4, list_text(levels[k].words[a]).replace(" ", ""), 7, INK, "start")
    for i in range(len(notes)):
        s.text(20, place.foot + 20 * Float64(i), notes[i], 13, INK, "start")
    save(s, path, Int(place.width), Int(place.foot + 20 * Float64(len(notes))))
