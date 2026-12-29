"""Nodes at each depth of the limit graph of 01^w, and their delays.

Run from research/:
    mojo build -I mojo mojo/limit_shells.mojo -o /tmp/limit_shells
    /tmp/limit_shells 14

The argument N is the deepest shell. N = 14 takes about a second, and each
further shell costs about 17 times the one before.

Stage k of the loop holds the ball of radius k of G_{k+1}. Balls of radius R
agree with the limit from G_{R+2} on, so stage N + 1 gives shells 0 .. N.
"""

from std.sys import argv
from std.testing import assert_equal, assert_true

from unfolding.limit import (
    Ball,
    component_without,
    finite_side,
    next_ball,
    node_depths,
    one_vertex,
    path_lengths_to,
    shell_counts,
)


def neighbour(ball: Ball, v: Int, depth: Int, degree: Int) raises -> Int:
    for i in range(ball.start[v], ball.start[v + 1]):
        var u = Int(ball.adj[i])
        if ball.depth[u] == depth and ball.degree(u) == degree:
            return u
    raise Error("no such neighbour")


def blind_alley(ball: Ball, gateway: Int) raises:
    """Section 6 of docs/growth/limit.md: the gateway and its copies at depths 4 and 6
    cut off 27 vertices, among them the one named b there.
    """
    var w4 = neighbour(ball, gateway, 4, 10)
    var found = 0
    for i in range(ball.start[w4], ball.start[w4 + 1]):
        var b = Int(ball.adj[i])
        if ball.depth[b] != 5 or ball.degree(b) != 7:
            continue
        var shallow = 0
        for j in range(ball.start[b], ball.start[b + 1]):
            var u = Int(ball.adj[j])
            shallow += 1 if ball.depth[u] == 4 and ball.degree(u) == 5 else 0
        if shallow == 2:
            var w6 = neighbour(ball, b, 6, 16)
            assert_equal(component_without(ball, b, [gateway, w4, w6]), 27)
            found += 1
    assert_equal(found, 1)
    print("blind alley: 27 vertices behind the gateway and its two copies")


def main() raises:
    var args = argv()
    var top = Int(args[1]) if len(args) > 1 else 13

    var ball = one_vertex()
    for radius in range(1, top + 1):
        ball = next_ball(ball, radius)

    # Stage top + 1, counted without building it.
    var lengths = path_lengths_to(ball, top)
    var a = shell_counts(node_depths(ball, lengths), top)

    var known: List[Int] = [
        1, 2, 3, 5, 9, 15, 27, 55, 108, 210, 421, 841, 1683, 3365, 6731,
        13461, 26923,
    ]
    print("depth  nodes  nodes - 2 * previous  S / 2^n")
    var below = 0
    for n in range(top + 1):
        var step = a[n] - 2 * a[n - 1] if n > 0 else 0
        print(n, a[n], step, Float64(below) / Float64(1 << n))
        if n < len(known):
            assert_equal(a[n], known[n])
        # Proved: S_n - S_h <= a_n <= S_n - 1, h = ceil((n + 3) / 2).
        if n >= 3:
            var h = (n + 4) // 2
            var head = 0
            for j in range(min(h, n)):
                head += a[j]
            assert_true(below - head <= a[n] and a[n] <= below - 1)
        # Proved: 14 vertices and, at odd depth, the gateway have no node.
        if n >= 9:
            assert_true(a[n] <= below - 14 - n % 2)
        # Conjectured, and seen so far: nothing else is missing.
        if n >= 11:
            assert_equal(a[n], below - 15 + (1 - n % 2))
        below += a[n]

    # Proved in the write-up: a vertex at distance t >= 5 from the next root
    # has paths of every length t, t + 2, ..., up to 2t - 5.
    for v in range(ball.size()):
        var t = ball.depth[v] + 1
        if t >= 5 and v != ball.root:
            var length = t
            while length <= min(2 * t - 5, top):
                assert_true((lengths[v] >> UInt64(length)) & 1 == 1)
                length += 2
    print("delay theorem holds in the ball of radius", top)

    # The gateway: the one vertex of degree 8 at depth 3 cuts off 14 vertices.
    if top >= 7:
        var sides = 0
        for v in range(ball.size()):
            if ball.depth[v] == 3 and ball.degree(v) == 8:
                assert_equal(finite_side(ball, v), 14)
                sides += 1
                if top >= 11:
                    blind_alley(ball, v)
        assert_equal(sides, 1)
        print("gateway: 14 vertices on its finite side")
    print("all checks passed")
