"""Put the G6 bounds of lengths/g6-stationary.txt into the store, and count G7.

    mojo run -I mojo mojo/save_g6.mojo      (from research/)

Every length from dist(v) to the lower bound is witnessed (search_g6.mojo); the
upper bound is certified (lengths/upper.py). The lengths between are open.
"""

from unfolding.store import Lengths, Size, distances, find_word, history_graph, next_size, parse_word, save


def main() raises:
    var roots: List[String] = ["0", "0.0", "0.0.0", "0.0.0.0", "0.0.0.0.0", "0.0.0.0.0.0"]
    var before = roots.copy()
    _ = before.pop()
    var h = history_graph("store", before)
    var n = h.graph.size()
    var r = find_word(h.words, parse_word(roots[5]))
    var dist = distances(h.graph, r)
    var lengths = Lengths(n)
    var rows = 0
    with open("lengths/g6-stationary.txt", "r") as f:
        for line in f.read().split("\n"):
            var text = String(line)
            if text == "" or text.startswith("#"):
                continue
            var part = text.split(" ")
            var v = find_word(h.words, parse_word(String(part[0])))
            var low = atol(String(part[1]))
            var high = atol(String(part[2]))
            for d in range(dist[v], high + 1, 2):
                if d <= low:
                    lengths.found[v * n + d] = True
                else:
                    lengths.open[v * n + d] = True
            rows += 1
    if rows != n:
        raise Error("the table does not cover the graph")
    lengths.searched = 1 << 62  # beyond any budget of the plain search
    save("store", roots, h.graph, lengths)
    var low = next_size(h.graph, lengths)
    var high = next_size(h.graph, lengths, upper=True)
    print("G7 nodes:", low.nodes, "to", high.nodes)
    print("G7 edges:", low.edges, "to", high.edges)
