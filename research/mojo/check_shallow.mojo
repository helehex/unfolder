"""The ball about the root of an anchored history (docs/hardness/compute.md).

A history word w in {0,1}^(k-1) picks each next root: 0 the origin, 1 the stay
leaf. Only the ball of radius R is built, so k runs far past the graphs that can
be built whole. Checks, for every word up to a length and every R up to a bound:

- the balls are those of the full graphs (every word to G5);
- a node is fixed by its distances e_i to the roots, which never fall, so a
  ball has at most C(k - 1 + R, R) nodes;
- stuttering a column of a node or an edge gives a node or an edge (Theorem 1);
- every node shrinks to a node of a short word, by deleting stutter columns.
"""

from unfolding.ball import (
    Ball, around, code_of, distances, key, levels, step, stutter, word_of,
)
from unfolding.history import Step, history


def binomial(n: Int, k: Int) -> Int:
    var c = 1
    for i in range(k):
        c = c * (n - i) // (i + 1)
    return c


def check_against_graphs(radius: Int) raises:
    """Every word to G5: the ball is the ball of the built graph."""
    var table = levels(radius, 4)
    var count = 0
    for n in range(1, 5):
        for code in range(1 << n):
            var w = word_of(code, n)
            var roots = List[String]()
            var name = String("0")
            for i in range(n):
                roots.append(name)
                name += String(w[i])
            var h = history(roots)
            ref g = h[n]
            var whole = Ball()
            whole.words = g.words.copy()
            whole.adj = g.graph().adj.copy()
            var near = around(whole, g.find(name), radius)
            ref mine = table[n].balls[code]
            if len(near.words) != len(mine.words):
                raise Error("ball of the wrong size at " + name)
            for i in range(len(near.words)):
                var k = key(near.words[i])
                if k not in table[n].index[code]:
                    raise Error("node missing from the ball: " + k)
                var j = table[n].index[code][k]
                var a = List[String]()
                for v in near.adj[i]:
                    a.append(key(near.words[v]))
                var b = List[String]()
                for v in mine.adj[j]:
                    b.append(key(mine.words[v]))
                if len(a) != len(b):
                    raise Error("wrong degree in the ball at " + k)
                for n in a:
                    if n not in b:
                        raise Error("edge missing from the ball at " + k)
            count += 1
    print("R =", radius, ": balls match the built graphs for", count, "words to G5")


def inserted(x: List[Int], w: List[Int], i: Int) -> List[Int]:
    """x with column i stuttered once more."""
    var e = distances(x, w)
    var out = List[Int]()
    for j in range(len(x)):
        out.append(x[j])
        if j == i:
            out.append(e[i])
    return out^


def widened(w: List[Int], i: Int) -> List[Int]:
    """w with a 0 step after column i."""
    var out = List[Int]()
    if i == 0:
        out.append(0)
    for j in range(len(w)):
        out.append(w[j])
        if j + 1 == i:
            out.append(0)
    return out^


def check(radius: Int, longest: Int) raises:
    var table = levels(radius, longest)
    var stutters = 0
    var deletions = 0
    var lost = 0
    var shortest = List[Int](length=longest + 1, fill=0)
    for n in range(longest + 1):
        for code in range(1 << n):
            var w = word_of(code, n)
            var ones = 0
            for a in w:
                ones += a
            ref ball = table[n].balls[code]
            if len(ball.words) > binomial(n + radius, radius):
                raise Error("a ball has more than C(k - 1 + R, R) nodes")
            var seen = Dict[String, Bool]()
            for v in range(len(ball.words)):
                ref x = ball.words[v]
                var e = distances(x, w)
                for i in range(1, n + 1):
                    if e[i] > radius or (e[i] > 0 and e[i - 1] > e[i] - w[i - 1]):
                        raise Error("distances to the roots fall")
                var fixed = key(e)
                if fixed in seen:
                    raise Error("two nodes with the same distances")
                seen[fixed] = True

                if n < longest:
                    for i in range(n + 1):
                        var more = widened(w, i)
                        var c = code_of(more)
                        var y = key(inserted(x, w, i))
                        if y not in table[n + 1].index[c]:
                            raise Error("stutter is not a node: " + y)
                        var j = table[n + 1].index[c][y]
                        for u in ball.adj[v]:
                            var z = key(inserted(ball.words[u], w, i))
                            var found = False
                            for t in table[n + 1].balls[c].adj[j]:
                                if key(table[n + 1].balls[c].words[t]) == z:
                                    found = True
                            if not found:
                                raise Error("stutter is not an edge: " + y + " " + z)
                        stutters += 1

                var minimal = True
                for i in range(1, n + 1):
                    if not stutter(x, w, i):
                        continue
                    var less = List[Int]()
                    var y = List[Int]()
                    for j in range(n + 1):
                        if j != i:
                            y.append(x[j])
                    for j in range(n):
                        if j != i - 1:
                            less.append(w[j])
                    deletions += 1
                    if key(y) in table[n - 1].index[code_of(less)]:
                        minimal = False
                    else:
                        lost += 1
                # by forgetting, only words with at most `radius` ones are new
                if minimal and ones <= radius:
                    shortest[n] += 1
    print("R =", radius, " words to length", longest)
    print("  stuttered nodes checked:", stutters)
    print("  deletions of a stutter column:", deletions, " leaving the ball:", lost)
    var line = String("  nodes that do not shrink, by word length:")
    for n in range(longest + 1):
        line += " " + String(shortest[n])
    print(line)


def check_origin() raises:
    """Along the always-origin history: seeds by radius, and |B_2|."""
    var expected = [2, 4, 7, 18, 39]
    for radius in range(1, 6):
        var found = 0
        var ball = Ball()
        var before = Dict[String, Bool]()
        for n in range(12 if radius < 5 else 11):
            if n > 0:
                ball = step(ball, 0, radius)
            var w = List[Int](length=n, fill=0)
            var here = Dict[String, Bool]()
            for x in ball.words:
                here[key(x)] = True
                var seed = True
                for i in range(1, n + 1):
                    if stutter(x, w, i):
                        var y = x.copy()
                        _ = y.pop(i)
                        if key(y) in before:
                            seed = False
                if seed:
                    found += 1
            var k = n + 1
            if radius == 2 and k >= 2 and len(ball.words) != k * (k + 1) // 2 - 1:
                raise Error("the ball of radius 2 has the wrong size")
            before = here^
        if found != expected[radius - 1]:
            raise Error("wrong number of seeds at radius " + String(radius))
        print("R =", radius, " along the origin:", found, "seeds")


def main() raises:
    for radius in range(1, 4):
        check_against_graphs(radius)
    check(1, 12)
    check(2, 12)
    check(3, 11)
    check(4, 11)
    check_origin()
