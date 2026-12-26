"""The paths of the cut lemma (../docs/cuts.md), built and checked.

A box has the points x with 0 <= x[j] <= side[j] and all x[j] of one parity; an
edge changes every coordinate by one. A walk that enters at z spends an even
length l on a meander in axes 0 and 1, steps off it, and walks a shortest way to
any point with x[2] >= z[2] + 2. This builds every such walk on small boxes and
checks that it is a path of length l + 1 + (distance after the first step).

Run from research/: `mojo run experiments/cut_gadget.mojo`. Tested with Mojo 1.3.0.
"""


def meander(n: Int, depths: List[Int]) -> List[Tuple[Int, Int]]:
    """Lemma 1 of rooted-growth.md: from (0, 0) to (4n, 0), one tooth per block.
    """
    var path: List[Tuple[Int, Int]] = [(0, 0)]
    for j in range(n):
        var c = 4 * j
        var t = depths[j]
        for y in range(1, t + 1):
            path.append((c + y % 2, y))
        path.append((c + 1 + t % 2, t + 1))
        for y in range(t, 0, -1):
            path.append((c + 2 + y % 2, y))
        path.append((c + 4, 0))
    return path^


def towards(at: Int, goal: Int, floor: Int, side: Int) -> Int:
    """One step of a coordinate: to the goal, then back and forth beside it."""
    if at < goal:
        return at + 1
    if at > goal:
        return at - 1
    return at + 1 if at + 1 <= side and at - 1 < floor else (at - 1 if at - 1 >= floor else at + 1)


def check(side: List[Int], n: Int, h: Int) raises -> Int:
    var d = len(side)
    var checked = 0
    var points = 1
    for s in side:
        points *= s + 1

    def point(code: Int) {imm side, imm d} -> List[Int]:
        var x = List[Int]()
        var rest = code
        for j in range(d):
            x.append(rest % (side[j] + 1))
            rest //= side[j] + 1
        return x^

    def one_parity(x: List[Int]) -> Bool:
        for v in x:
            if (v - x[0]) % 2 != 0:
                return False
        return True

    for zc in range(points):
        var z = point(zc)
        var low = one_parity(z)
        for j in range(d):
            low = low and 2 * z[j] <= side[j]
        if not low:
            continue
        for total in range(4 * n, 2 * n * h + 1, 2):
            var extra = (total - 4 * n) // 2
            var depths = List[Int]()
            for _ in range(n):
                var e = min(extra, h - 2)
                depths.append(1 + e)
                extra -= e
            var flat = meander(n, depths)
            var start = List[List[Int]]()
            for t in range(len(flat)):
                var x = z.copy()
                x[0] = z[0] + flat[t][0]
                x[1] = z[1] + flat[t][1]
                for j in range(2, d):
                    x[j] = z[j] + t % 2
                start.append(x^)
            # step off the meander: a new column, and one up in every axis
            var first = start[len(start) - 1].copy()
            for j in range(d):
                first[j] += 1
            for tc in range(points):
                var goal = point(tc)
                if not one_parity(goal) or goal[2] < z[2] + 2:
                    continue
                var path = start.copy()
                var at = first.copy()
                var far = 0
                for j in range(d):
                    far = max(far, abs(goal[j] - first[j]))
                path.append(at.copy())
                for _ in range(far):
                    for j in range(d):
                        var floor = z[2] + 2 if j == 2 else 0
                        at[j] = towards(at[j], goal[j], floor, side[j])
                    path.append(at.copy())
                verify(path, side, goal, total + 1 + far)
                checked += 1
    return checked


def verify(path: List[List[Int]], side: List[Int], goal: List[Int], length: Int) raises:
    if len(path) != length + 1:
        raise Error("wrong length")
    var seen = Dict[Int, Bool]()
    for t in range(len(path)):
        var code = 0
        for j in range(len(side)):
            var v = path[t][j]
            if v < 0 or v > side[j]:
                raise Error("left the box")
            if t > 0 and abs(v - path[t - 1][j]) != 1:
                raise Error("not an edge")
            code = code * (side[j] + 1) + v
        if code in seen:
            raise Error("not self-avoiding")
        seen[code] = True
    for j in range(len(side)):
        if path[len(path) - 1][j] != goal[j]:
            raise Error("missed the target")


def main() raises:
    var three: List[Int] = [18, 8, 8]
    print("box 18 x 8 x 8, two teeth of height 4:", check(three, 2, 4), "paths checked")
    var four: List[Int] = [10, 8, 6, 6]
    print("box 10 x 8 x 6 x 6, one tooth of height 4:", check(four, 1, 4), "paths checked")
