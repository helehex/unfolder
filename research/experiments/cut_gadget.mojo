"""The paths of the cut lemma (../docs/growth/cuts.md), built and checked.

A box has the points x with 0 <= x[j] <= side[j] and all x[j] of one parity; an
edge changes every coordinate by one. From z, a long path is folded through m-1
axes, a meander of even length l runs along it into axis m-1, the walk steps off
it, and then walks a shortest way to any point with x[m] >= z[m] + 2. This builds
every such walk on small boxes and checks that it is a path of length
l + 1 + (distance after the first step).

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


def fold(side: List[Int], k: Int, z: List[Int]) -> List[List[Int]]:
    """A long path in axes 0 .. k-1 from z: axis 0 straight, then each further
    axis is crossed by the teeth of a meander along the path so far.
    """
    var path = List[List[Int]]()
    for i in range(side[0] // 2 + 1):
        var x: List[Int] = [z[0] + i]
        path.append(x^)
    for j in range(1, k):
        var h = side[j] // 2
        var n = (len(path) - 2) // 4
        var full = List[Int]()
        for _ in range(n):
            full.append(h - 1)
        var longer = List[List[Int]]()
        for step in meander(n, full):
            var x = path[step[0]].copy()
            x.append(z[j] + step[1])
            longer.append(x^)
        path = longer^
    return path^


def check(side: List[Int], m: Int) raises -> Int:
    """Folds m-1 axes into one path, meanders over it into axis m-1, steps off,
    and walks to every point with x[m] >= z[m] + 2.
    """
    var d = len(side)
    var h = side[m - 1] // 2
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
        var base = fold(side, m - 1, z)
        var n = (len(base) - 2) // 4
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
                var x = base[flat[t][0]].copy()
                x.append(z[m - 1] + flat[t][1])
                for j in range(m, d):
                    x.append(z[j] + t % 2)
                start.append(x^)
            # step off the meander: a new column, and one up in every axis
            var first = base[4 * n + 1].copy()
            first.append(z[m - 1] + 1)
            for j in range(m, d):
                first.append(z[j] + 1)
            for tc in range(points):
                var goal = point(tc)
                if not one_parity(goal) or goal[m] < z[m] + 2:
                    continue
                var path = start.copy()
                var at = first.copy()
                var far = 0
                for j in range(d):
                    far = max(far, abs(goal[j] - first[j]))
                path.append(at.copy())
                for _ in range(far):
                    for j in range(d):
                        var floor = z[m] + 2 if j == m else 0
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
    # (sides, m): m axes carry the meander, the next one is crossed afterwards.
    var two: List[Int] = [18, 8, 8]
    print("m = 2, box 18 x 8 x 8:", check(two, 2), "paths checked")
    var three: List[Int] = [20, 8, 6, 6]
    print("m = 3, box 20 x 8 x 6 x 6:", check(three, 3), "paths checked")
    var four: List[Int] = [20, 8, 6, 4, 6]
    print("m = 4, box 20 x 8 x 6 x 4 x 6:", check(four, 4), "paths checked")
