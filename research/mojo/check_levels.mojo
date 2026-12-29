"""The column levels of G6 of 0^w (docs/paths/window.md, "Column levels").

    mojo run -I mojo mojo/check_levels.mojo      (from research/)

A node of G6 is (u, d), u a node of G5. The own-parity depths of a column are d in D(u);
every other node of the column is a stay leaf, (u, d + 1) with d in D(u).

1. The stay-leaf corollary, l(u, d + 1) = l(u, d) + 1, on U(U(G, r), s) for every graph G
   of G1 to G3 of every history and every r and s, and on the saved G6 table.
2. The level of a column: the value of l(u, d) taken most often over d in D(u). Which
   columns have which level, how far from the ends of the column the other values are,
   and whether each level is certified (lower bound equal to upper bound).
3. A leaf u of G5 has the level of its neighbour plus one.
"""

from std.testing import assert_equal, assert_true

from unfolding.graph import Graph, path_lengths, unfold, unfold_from
from unfolding.histories import next_level, stationary
from unfolding.levels import Table, column_level, own_depths
from unfolding.symmetry import vertex_orbits


def longest(row: List[Bool]) -> Int:
    var l = -1
    for d in range(len(row)):
        if row[d]:
            l = d
    return l


def check_corollary() raises:
    """Exact, on small graphs: the longest path to (v, d + 1) is one longer than to (v, d)."""
    var level = List[Graph]()
    level.append(Graph(1))
    var cases = 0
    var pairs = 0
    for k in range(3):
        if k:
            level = next_level(level)
        for g in level:
            for r in vertex_orbits(g):
                var table = path_lengths(g, r)
                var u = unfold(g, r)
                ref h = u.graph
                var index = Dict[String, Int]()
                for i in range(h.size()):
                    index[String(u.vertex[i]) + "," + String(u.depth[i])] = i
                for s in vertex_orbits(h):
                    var up = path_lengths(h, s)
                    for i in range(h.size()):
                        var v = u.vertex[i]
                        var d = u.depth[i]
                        if d >= g.size() or not table[v][d]:
                            continue
                        var leaf = index[String(v) + "," + String(d + 1)]
                        if leaf == s:
                            continue
                        assert_equal(len(h.adj[leaf]), 1)
                        var l = longest(up[i])
                        assert_equal(longest(up[leaf]), l + 1 if l >= 0 else -1)
                        pairs += 1
                    cases += 1
    print("corollary:", cases, "(G, r, s),", pairs, "node and leaf pairs, no exception")


def main() raises:
    check_corollary()

    var words = List[String]()
    var five = stationary(5, words)
    ref g = five[0]
    var own = path_lengths(g, 0)
    var table = Table("lengths/g6-stationary.txt")

    var level = List[Int](length=g.size(), fill=-1)
    var stays = 0
    var others = 0
    var from_bottom = 0
    var from_top = 0
    var uncertified = 0
    for u in range(g.size()):
        var depths = own_depths(own[u])
        level[u] = column_level(table, words[u], depths)
        if u:  # the origin column has one own-parity node, the root
            for d in depths:
                var key = words[u] + "." + String(d)
                var leaf = words[u] + "." + String(d + 1)
                assert_equal(table.lower[leaf], table.lower[key] + 1)
                stays += 1
        var certified = False
        for d in depths:
            var key = words[u] + "." + String(d)
            if table.lower[key] != level[u]:
                others += 1
                # the distance to the nearer end of the column
                var low = d - depths[0]
                var high = depths[len(depths) - 1] - d
                if low <= high:
                    from_bottom = max(from_bottom, low)
                else:
                    from_top = max(from_top, high)
            elif table.upper[key] == level[u]:
                certified = True
        uncertified += 0 if certified or not u else 1
    print("table: l(u, d + 1) = l(u, d) + 1 at", stays, "pairs")
    assert_true(others == 53 and from_bottom == 4 and from_top == 2 and uncertified == 0)
    print("off level:", others, "own-parity nodes, within", from_bottom, "of the bottom and", from_top, "of the top")
    print("columns with no certified node at their level:", uncertified)

    var words4 = List[String]()
    var four = stationary(4, words4)
    var live = unfold(four[0], four[1]).alive.copy()  # node i of U(G4) is node i of G5
    assert_equal(len(live), g.size())

    var dead = 0
    for u in range(1, g.size()):
        if not live[u] and not g.has_edge(u, 0):
            var around = 0
            for w in g.adj[u]:
                around = max(around, level[w])
            assert_equal(level[u], around + 1)
            dead += 1
    print("dead nodes u of G5 (not by the origin) at 1 + the largest level of a neighbour:", dead)

    print("live nodes u of G5, level by distance e from the origin:")
    var exceptions = 0
    var alive_count = 0
    var usual = [0, 487, 486, 487, 488, 487, 488, 487]
    for u in range(1, g.size()):
        if live[u]:
            var e = own_depths(own[u])[0]
            alive_count += 1
            if level[u] != usual[e]:
                exceptions += 1
                print("  exception:", words[u], "e =", e, "level", level[u], "instead of", usual[e])
    assert_equal(exceptions, 1)
    assert_equal(alive_count, 24)
    print("  ", alive_count, "live nodes; e = 1..7 has level 487 486 487 488 487 488 487, one exception")
