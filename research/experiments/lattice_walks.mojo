"""Walks on the unfolding lattice with no stopping rule (docs/rule/lattice.md, "Walks
with no stopping rule"): the merge count triangles, how fast walks come back to the
origin, how many walks the total unfolding has, and how many jumps a walk makes.

Run from research/ (about a minute):

    mojo run -I mojo experiments/lattice_walks.mojo
"""

from std.math import log, sqrt, acos, pi
from std.random import seed, random_float64

from unfolding.counts import Region, CHAMBER, reset_count, clocked_counts, returns


def triangles() raises:
    print("reset clock, level 2: M(v, d), one row per depth")
    for d in range(6):
        var row = String()
        for v in range(8):
            row += String(reset_count([v, d])) + " "
        print(" ", row)
    print("no reset, level 2: N(a, t), one row per time")
    var two = clocked_counts(2, 7)
    for t in range(7):
        var row = String()
        for i in range(t + 1):
            row += String(two[1][t][i]) + " "
        print(" ", row)
    print("no reset, level 3: N(a1, a2, t), one block per time")
    var three = clocked_counts(3, 5)
    for t in range(5):
        var row = String()
        for i in range(three[0].size()):
            if three[1][t][i]:
                row += String("(", three[0].points[i][0], three[0].points[i][1], "):", three[1][t][i], " ")
        print(" ", row)


def exponents() raises:
    """The share c_n / (2^(k+1) - 1)^n falls like n^-alpha."""
    var whitened = 2 * pi / acos(-0.2)
    print("predicted alpha: k=1 1.5, k=2", 1 + whitened)
    var runs: List[Tuple[Int, Int, Int]] = [(1, 4096, 400), (2, 2048, 260), (3, 512, 110)]
    for run in runs:
        var k = run[0]
        var shares = returns(k, run[1], run[2])
        var found = List[Float64]()
        var n = run[1] // 8
        while 2 * n <= run[1]:
            found.append(log(shares[n] / shares[2 * n]) / log(2.0))
            n *= 2
        var line = String("k=", k, " alpha from doubling n:")
        for a in found:
            line += " " + String(a)
        # the error falls like 1 / n
        line += "  extrapolated " + String(2 * found[len(found) - 1] - found[len(found) - 2])
        print(line)


def change(x: List[Int], i: Int, last: Int, mut word: List[Int], mut next: List[List[Int]]):
    """Entries i .. k-2 each change by one, staying strictly increasing."""
    if i == len(x) - 1:
        next.append(word.copy())
        return
    for step in [-1, 1]:
        var y = x[i] + step
        if y > last:
            word[i] = y
            change(x, i + 1, y, word, next)
    word[i] = x[i]


def moves_from(x: List[Int], mut next: List[List[Int]]):
    """The moves of the total unfolding from the label x of the standard clock,
    with no walk stopped: the jump, and every step on the graph."""
    var k = len(x)
    var t = x[k - 1] if k else 0
    var jump = x.copy()
    jump.append(t + 1)
    next.append(jump^)
    if not k:
        return
    var word = x.copy()
    word[k - 1] = t + 1
    next.append(word.copy())  # the stay

    for prefix in range(k - 1):
        change(x, prefix, x[prefix - 1] if prefix else 0, word, next)


def totals(times: Int) raises:
    """All walks of t moves of the total unfolding, and their mean label length.
    A label ending at time t is a set of times, so a bit mask below 2^t."""
    print("all walks of t moves: t, walks, labels, mean label length, log2(walks) / t^2")
    var now = Dict[Int, Float64]()
    now[0] = 1.0
    for t in range(1, times + 1):
        var after = Dict[Int, Float64]()
        for entry in now.items():
            var x = List[Int]()
            for b in range(t):
                if (entry.key >> b) & 1:
                    x.append(b + 1)
            var next = List[List[Int]]()
            moves_from(x, next)
            for y in next:
                var mask = 0
                for a in y:
                    mask |= 1 << (a - 1)
                after[mask] = after.get(mask, 0.0) + entry.value
        now = after^
        var walks = 0.0
        var length = 0.0
        for entry in now.items():
            var bits = 0
            var mask = entry.key
            while mask:
                bits += mask & 1
                mask >>= 1
            walks += entry.value
            length += entry.value * Float64(bits)
        print(" ", t, walks, len(now), length / walks, log(walks) / log(2.0) / Float64(t * t))


def even_choices(walks: Int, moves: Int):
    """The mean label length of walks that pick each open move equally often,
    counting the moves without listing them."""
    var marks: List[Int] = [10, 100, 1000, 10000]
    var mean = List[Float64](length=len(marks), fill=0.0)
    seed(7)
    for _ in range(walks):
        # just after the first jump. x holds the positions, the label without its
        # time, as a_i - i: 0 <= x_1 <= x_2 <= ...
        var x = List[Int]()
        var t = 0  # steps taken
        var mark = 0
        for move in range(2, moves + 1):
            var k = len(x)
            # down[i], up[i]: words for entries i.. when entry i goes down or up
            var down = List[Float64](length=k + 1, fill=0.0)
            var up = List[Float64](length=k + 1, fill=0.0)
            for i in reversed(range(k)):
                for side in range(2):
                    var y = x[i] + (1 if side else -1)
                    var ways = 0.0
                    if i == k - 1:
                        ways = 1.0 if 0 <= y and y <= t + 1 else 0.0
                    elif y >= 0:
                        if x[i + 1] - 1 >= y:
                            ways += down[i + 1]
                        if x[i + 1] + 1 >= y:
                            ways += up[i + 1]
                    if side:
                        up[i] = ways
                    else:
                        down[i] = ways
            # the jump, the stay, then the steps that keep a prefix of length p
            var weights = List[Float64]()
            var total = 2.0
            for p in range(k):
                var low = x[p - 1] if p else 0
                var w = (down[p] if x[p] - 1 >= low else 0.0) + (up[p] if x[p] + 1 >= low else 0.0)
                weights.append(w)
                total += w
            var pick = random_float64(0.0, total)
            if pick < 1.0:
                x.append(t)
            else:
                pick -= 2.0
                if pick >= 0.0:  # not the stay
                    var p = 0
                    while p < k - 1 and pick >= weights[p]:
                        pick -= weights[p]
                        p += 1
                    var low = x[p - 1] if p else 0
                    for i in range(p, k):
                        var d = down[i] if x[i] - 1 >= low else 0.0
                        var u = up[i] if x[i] + 1 >= low else 0.0
                        x[i] += -1 if random_float64(0.0, d + u) < d else 1
                        low = x[i]
                t += 1
            if mark < len(marks) and move == marks[mark]:
                mean[mark] += Float64(len(x) + 1)
                mark += 1
    print("even choices,", walks, "walks: moves, mean label length, log2(moves)")
    for i in range(len(marks)):
        if marks[i] <= moves:
            print(" ", marks[i], mean[i] / Float64(walks), log(Float64(marks[i])) / log(2.0))


def main() raises:
    triangles()
    exponents()
    totals(19)
    even_choices(200, 10000)
