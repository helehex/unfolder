"""Lengths under the repeated edge rule (undirected), against two guesses.
From research/:

    mojo run -I mojo -I experiments experiments/edge_lengths.mojo

For each rooted graph and end u: is D(u) an interval, and is its largest member
|E| + |V| - t(u), with t(u) the size of a smallest T-join for T = the odd
vertices plus r and u (symmetric difference)?
"""

from memories import rooted_graphs, describe
from unfolding.repeats import Search, unfold, distances, edges, Adj, TRAIL, BUDGET, Trail


def smallest_joins(g: Adj) -> Dict[Int, Int]:
    """For every set T of vertices (a bit mask), the fewest edges that have odd
    degree exactly on T. All edge subsets, so only for few edges."""
    var toggles: List[Int] = [0]
    var sizes: List[Int] = [0]
    for u in range(len(g)):
        for w in g[u]:
            if u < w:
                var flip = (1 << u) | (1 << w)
                for i in range(len(toggles)):
                    toggles.append(toggles[i] ^ flip)
                    sizes.append(sizes[i] + 1)
    var best = Dict[Int, Int]()
    for i in range(len(toggles)):
        var key = toggles[i]
        var size = sizes[i]
        var old = best.get(key)
        if not old or size < old.value():
            best[key] = size
    return best^


struct Tally(Movable):
    var ends: Int
    var gaps: Int
    var short: Int
    var bipartite_gaps: Int

    def __init__(out self):
        self.ends = 0
        self.gaps = 0
        self.short = 0
        self.bipartite_gaps = 0


def bipartite(g: Adj) -> Bool:
    var dist = distances(g, 0)
    for u in range(len(g)):
        for w in g[u]:
            if (dist[u] + dist[w]) % 2 == 0:
                return False
    return True


def check(g: Adj, mut tally: Tally, label: String) raises:
    var s = Search(len(g), Trail())
    s.visit(g, 0)
    if s.steps >= BUDGET:
        print("  cut off:", label)
        return
    var best = smallest_joins(g)
    var odd = 0
    for u in range(len(g)):
        if len(g[u]) % 2 == 1:
            odd |= 1 << u
    var two = bipartite(g)
    var shown = False
    for u in range(len(g)):
        var low = -1
        var high = -1
        var count = 0
        for d in range(len(s.seen[u])):
            if s.seen[u][d]:
                if low < 0:
                    low = d
                high = d
                count += 1
        tally.ends += 1
        if count != high - low + 1:
            tally.gaps += 1
            if two:
                tally.bipartite_gaps += 1
                if not shown and tally.bipartite_gaps == 1:
                    shown = True
                    print("  first gap in a bipartite graph:", describe(g), "root 0, end", u)
        var want = edges(g) + len(g) - best[odd ^ 1 ^ (1 << u)]
        if high > want:
            raise Error("longer than the T-join bound")
        if high < want:
            tally.short += 1


def report(tally: Tally, label: String):
    print(
        label, ": ", tally.ends, " ends, ", tally.gaps, " with a gap (", tally.bipartite_gaps,
        " in bipartite graphs), ", tally.short, " below |E| + |V| - t", sep="",
    )


def main() raises:
    var history = Tally()
    var g: Adj = [List[Int]()]
    for k in range(1, 4):
        check(g, history, String("G", k))
        if k < 3:
            g = unfold(g, 0, TRAIL).graph.copy()
    report(history, "always-origin history, G1 to G3")
    var all = Tally()
    for graph in rooted_graphs(6):
        if edges(graph) <= 9:
            check(graph, all, describe(graph))
    report(all, "rooted graphs, <= 6 vertices and <= 9 edges")
