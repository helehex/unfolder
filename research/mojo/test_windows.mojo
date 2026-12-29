"""Tests of `unfolding.windows`: the flow against plain search on small graphs,
and every exchange ending in one walk."""

from unfolding.repeats import Adj, length_sets, distances
from unfolding.windows import States, longest_walk, interval_certified


def check(g: Adj, m: Int, searched: Bool) raises:
    var states = States(g, m)
    var sets = length_sets(g, 0, m) if searched else List[List[Bool]]()
    var dist = distances(g, 0)
    for u in range(len(g)):
        var got = longest_walk(states, m, 0, u)
        if got[1] != 1:
            raise Error("the exchanges leave pieces")
        if m == 3 and not interval_certified(states, len(g), 0, u, got[0]):
            raise Error("a length may be missing")
        if searched:
            if len(sets[u]) - 1 != got[0]:
                raise Error("search and flow differ")
            for d in range(dist[u], got[0] + 1):
                if not sets[u][d]:
                    raise Error("a length is missing")


def main() raises:
    var edge: Adj = [[1], [0]]
    var path: Adj = [[1], [0, 2], [1]]
    var lopsided: Adj = [[1, 2, 3, 4], [0], [0], [0], [0, 5], [4]]
    # larger ones have too many walks to search
    for m in range(2, 5):
        check(edge, m, True)
    for m in range(2, 4):
        check(path, m, True)
    for m in range(2, 7):
        check(lopsided, m, False)
    print("windows: ok")
