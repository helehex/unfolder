"""An independent set that bounds the longest path in the core of G_k of 0^w.

If I is independent, a path has at most |N(I)| + 1 nodes of I: after each node of I but the
last, the path steps to a neighbour, and these steps are distinct. So a path through a graph on
m nodes has at most m - |I| + |N(I)| + 1 nodes. The best I is a maximum-surplus set, found as
the Hall violator of a maximum matching in the bipartite double cover (Konig).

The program finds I in the 2-connected core of G4, G5, G6 (docs/window.md), checks directly
that I is independent and counts N(I) itself, and prints the bound against the known longest
path of the core (G5: 23 edges, G6: 490), plus the class sizes of the two-colouring.

Run from research/: mojo run -I mojo mojo/check_core_obstruction.mojo
"""

from std.testing import assert_true

from unfolding.graph import Graph, unfold
from unfolding.histories import stationary
from core_pendant import core_and_pendants


def try_augment(g: Graph, inside: List[Bool], u: Int, mut seen: List[Bool], mut match_r: List[Int]) -> Bool:
    for w in g.adj[u]:
        if not inside[w] or seen[w]:
            continue
        seen[w] = True
        if match_r[w] < 0 or try_augment(g, inside, match_r[w], seen, match_r):
            match_r[w] = u
            return True
    return False


def main() raises:
    # longest path (in edges) inside the core, from lengths/g6-stationary.txt and the G5 table
    var core_longest = [0, 0, 0, 0, 23, 490]
    for k in range(5, 7):
        var words = List[String]()
        var res = stationary(k, words)
        ref g = res[0]
        var core = core_and_pendants(g)
        var n = g.size()
        var colour = List[Int](length=n, fill=-1)
        colour[0] = 0
        var queue: List[Int] = [0]
        var head = 0
        while head < len(queue):
            var x = queue[head]
            head += 1
            for w in g.adj[x]:
                if colour[w] < 0:
                    colour[w] = 1 - colour[x]
                    queue.append(w)
        var cls0 = 0
        var cls1 = 0
        var match_r = List[Int](length=n, fill=-1)
        for v in range(n):
            if core.inside[v]:
                if colour[v] == 0:
                    cls0 += 1
                else:
                    cls1 += 1
                var seen = List[Bool](length=n, fill=False)
                _ = try_augment(g, core.inside, v, seen, match_r)
        # Hall violator: left nodes reachable from unmatched left nodes by alternating paths
        var match_l = List[Int](length=n, fill=-1)
        for w in range(n):
            if match_r[w] >= 0:
                match_l[match_r[w]] = w
        var in_i = List[Bool](length=n, fill=False)
        var reached = List[Bool](length=n, fill=False)
        var stack = List[Int]()
        for v in range(n):
            if core.inside[v] and match_l[v] < 0:
                in_i[v] = True
                stack.append(v)
        while len(stack) > 0:
            var u = stack.pop()
            for w in g.adj[u]:
                if core.inside[w] and not reached[w]:
                    reached[w] = True
                    var x = match_r[w]
                    if x >= 0 and not in_i[x]:
                        in_i[x] = True
                        stack.append(x)
        # direct checks, independent of the matching code
        var size_i = 0
        var is_nbr = List[Bool](length=n, fill=False)
        for v in range(n):
            if in_i[v]:
                size_i += 1
                for w in g.adj[v]:
                    assert_true(not in_i[w])  # independent
                    if core.inside[w]:
                        is_nbr[w] = True
        var size_n = 0
        for v in range(n):
            if is_nbr[v]:
                size_n += 1
        var bound_nodes = core.size - size_i + size_n + 1
        assert_true(bound_nodes >= core_longest[k - 1] + 1)
        # how many of I are dead nodes (no self-avoiding path of G_(k-1) ends there)?
        var prev_words = List[String]()
        var prev = stationary(k - 1, prev_words)
        var alive = unfold(prev[0], prev[1]).alive.copy()
        var dead_in_i = 0
        var dead_in_core = 0
        for v in range(n):
            if core.inside[v] and not alive[v]:
                dead_in_core += 1
                if in_i[v]:
                    dead_in_i += 1
        print("  dead nodes in the core:", dead_in_core, " of them in I:", dead_in_i, " I total:", size_i)
        if k == 6:
            # profile by depth d = last letter of the word
            var per_i = List[Int](length=30, fill=0)
            var per_n = List[Int](length=30, fill=0)
            for v in range(n):
                if in_i[v] or is_nbr[v]:
                    var parts = words[v].split(".")
                    var d = Int(String(parts[len(parts) - 1]))
                    if in_i[v]:
                        per_i[d] += 1
                    else:
                        per_n[d] += 1
            var line_i = String("  |I| by depth: ")
            var line_n = String("  |N(I)| by depth: ")
            for d in range(26):
                line_i += String(per_i[d]) + " "
                line_n += String(per_n[d]) + " "
            print(line_i)
            print(line_n)
        print("G" + String(k), "core", core.size, "classes", cls0, cls1, "| I", size_i, "N(I)", size_n,
              "| path nodes in core <=", bound_nodes, "known", core_longest[k - 1] + 1)
