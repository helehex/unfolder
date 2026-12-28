"""Two walks of the total unfolding side by side: how far apart their clocks and
their places get, over many random pairs.

A walk has two clocks: the jumps it has made, which is its label's length, and
its label's time, which lags its steps once it has stepped back.
"""

from unfolding.lazy import walk
from unfolding.merged import Merged, Search, mask
from unfolding.total import time


@fieldwise_init
struct Gaps(Movable):
    """`jumps[t][g]`: the pairs that are g jumps apart after t steps, and so on."""

    var jumps: List[List[Int]]
    var times: List[List[Int]]


def clock_gaps(pairs: Int, steps: Int) raises -> Gaps:
    var jumps = List[List[Int]]()
    var times = List[List[Int]]()
    for _ in range(steps + 1):
        jumps.append(List[Int](length=steps + 1, fill=0))
        times.append(List[Int](length=steps + 1, fill=0))
    for _ in range(pairs):
        var a = walk(steps)
        var b = walk(steps)
        for t in range(steps + 1):
            jumps[t][abs(len(a[t]) - len(b[t]))] += 1
            times[t][abs(time(a[t]) - time(b[t]))] += 1
    return Gaps(jumps^, times^)


def distances(g: Merged, pairs: Int, steps: Int) raises -> List[List[Int]]:
    """`result[t][d]`: the pairs that are d edges apart in g after t steps. g is
    cut no earlier than time `steps`."""
    var out = List[List[Int]]()
    for _ in range(steps + 1):
        out.append(List[Int](length=2 * steps + 1, fill=0))
    var search = Search(g)
    for _ in range(pairs):
        var a = walk(steps)
        var b = walk(steps)
        for t in range(steps + 1):
            var d = search.distance(g, mask(a[t]), mask(b[t]))
            if d < 0:
                raise Error("no path between two walks")
            out[t][d] += 1
    return out^


def mean(counts: List[List[Int]]) -> List[Float64]:
    var out = List[Float64]()
    for t in range(len(counts)):
        var total = 0
        var sum = 0
        for v in range(len(counts[t])):
            total += counts[t][v]
            sum += v * counts[t][v]
        out.append(Float64(sum) / Float64(total))
    return out^


def percentile(counts: List[List[Int]], percent: Int) -> List[Float64]:
    var out = List[Float64]()
    for t in range(len(counts)):
        var total = 0
        for c in counts[t]:
            total += c
        var v = 0
        var seen = counts[t][0]
        while 100 * seen < percent * total:
            v += 1
            seen += counts[t][v]
        out.append(Float64(v))
    return out^


@fieldwise_init
struct Line(Copyable, Movable):
    var slope: Float64
    var start: Float64
    """The value at 0."""
    var error: Float64
    """The root mean square distance of the points from the line."""

    def at(self, x: Float64) -> Float64:
        return self.start + self.slope * x


def fit(values: List[Float64], first: Int, power: Float64 = 1.0) -> Line:
    """Least squares of values[t] against t^power, over t from `first` on."""
    var n = Float64(len(values) - first)
    var sx = 0.0
    var sy = 0.0
    var sxx = 0.0
    var sxy = 0.0
    for t in range(first, len(values)):
        var x = Float64(t) ** power
        sx += x
        sy += values[t]
        sxx += x * x
        sxy += x * values[t]
    var slope = (n * sxy - sx * sy) / (n * sxx - sx * sx)
    var start = (sy - slope * sx) / n
    var off = 0.0
    for t in range(first, len(values)):
        var e = values[t] - start - slope * Float64(t) ** power
        off += e * e
    return Line(slope, start, (off / n) ** 0.5)
