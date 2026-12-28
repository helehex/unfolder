"""Where the nodes of the total unfolding go: down is time, one group of columns
per label length, and in a group one column for each node of the level before, in
its reading order (by time, then column)."""

from unfolding.total import Level, time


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
