"""The law of the first repeat time tau on large graphs, for docs/walks/walks.md.

Run from research/: mojo run -I mojo mojo/walk_length.mojo

P(tau > m) depends only on the ball of radius m about the root, and that ball of
G_(k+1) is built from the ball of G_k, so k can go far past the graphs that fit in
memory whole.
"""

from unfolding.limit import Ball, next_ball, one_vertex


def survive(ball: Ball, v: Int, d: Int, w: Float64, mut used: List[Bool], mut tail: List[Float64]):
    """Adds the weight of every self-avoiding path from the root to tail[length]."""
    tail[d] += w
    if d + 1 == len(tail):
        return
    used[v] = True
    var share = w / Float64(ball.degree(v) + 1)
    for i in range(ball.start[v], ball.start[v + 1]):
        var u = Int(ball.adj[i])
        if not used[u]:
            survive(ball, u, d + 1, share, used, tail)
    used[v] = False


def tails(ball: Ball, radius: Int) -> List[Float64]:
    """P(tau > m) for m = 0 .. radius."""
    var tail = List[Float64](length=radius + 1, fill=0.0)
    var used = List[Bool](length=ball.size(), fill=False)
    survive(ball, ball.root, 0, 1.0, used, tail)
    return tail^


def show(k: Int, ball: Ball, radius: Int, marks: List[Int]):
    var t = tails(ball, radius)
    var line = "  k = " + String(k) + "  ball " + String(ball.size()) + " nodes  "
    for m in marks:
        line += " P>" + String(m) + " " + String(t[m])
    print(line)


def main() raises:
    # Along 0^w the root stays the origin, node 0.
    var radii: List[Int] = [2, 3, 4, 5, 6]
    var last: List[Int] = [200, 80, 40, 28, 20]
    for i in range(len(radii)):
        var m = radii[i]
        print("0^w, radius", m)
        var ball = one_vertex()
        for k in range(2, last[i] + 1):
            ball = next_ball(ball, m)
            ball.root = 0
            if m == 2:
                # the proved formula (k - 1 - H(k-1)) / k
                var h = 0.0
                for j in range(1, k):
                    h += 1.0 / Float64(j)
                var want = (Float64(k - 1) - h) / Float64(k)
                if abs(tails(ball, 2)[2] - want) > 1e-9:
                    raise Error("P(tau > 2) differs from the formula at k = " + String(k))
            if k == 6 or k == 10 or k % 20 == 0 or k == last[i]:
                var marks = List[Int]()
                for j in range(1, m + 1):
                    marks.append(j)
                show(k, ball, m, marks)

    # Along 01^w the root is the stay leaf, and the ball of radius m settles.
    for m in [8, 10, 12]:
        print("01^w, radius", m)
        var ball = one_vertex()
        for _ in range(m + 3):
            ball = next_ball(ball, m)
        var marks = List[Int]()
        for j in range(2, m + 1, 2):
            marks.append(j)
        show(m + 4, ball, m, marks)
