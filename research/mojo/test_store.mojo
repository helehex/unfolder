"""Checks that stored histories agree with recomputed ones.

Run from research/: mojo run -I mojo mojo/test_store.mojo
"""

from std.subprocess import run
from std.testing import assert_equal, assert_true, assert_false

from unfolding.history import history
from unfolding.graph import Graph, unfold
from unfolding.store import (
    Lengths,
    decode,
    encode,
    find_word,
    history_graph,
    lengths_for,
    load,
    next_size,
    parse_word,
    search,
    word_text,
)


def edges(g: Graph) -> Int:
    var total = 0
    for v in range(g.size()):
        total += len(g.adj[v])
    return total // 2


def same(a: Graph, b: Graph) raises:
    assert_equal(a.size(), b.size())
    for v in range(a.size()):
        assert_equal(len(a.adj[v]), len(b.adj[v]))
        for w in b.adj[v]:
            assert_true(a.has_edge(v, w))


def raises_on(text: String, g: Graph, roots: List[String]) -> Bool:
    try:
        _ = decode(text, g, roots)
        return False
    except:
        return True


def every_history(store: String, roots: List[String], g: Graph, words: List[List[Int]], steps: Int, mut count: Int) raises:
    """All roots at every step: the store gives the graph `unfold` gives."""
    for r in range(g.size()):
        var next_roots = roots.copy()
        next_roots.append(word_text(words[r]))
        var u = unfold(g, r)
        var written = history_graph(store, next_roots)  # searches and stores
        var read = history_graph(store, next_roots, budget=0)  # only reads
        same(written.graph, u.graph)
        same(read.graph, u.graph)
        var lengths = load(store, next_roots, g, r).value().copy()
        var size = next_size(g, lengths)
        assert_equal(size.nodes, u.graph.size())
        assert_equal(size.edges, edges(u.graph))
        count += 1
        if steps > 1:
            every_history(store, next_roots, u.graph, read.words, steps - 1, count)


def main() raises:
    var store = String("build/test_store")
    # Records left by an earlier run would answer for the searches tested here.
    _ = run("rm -rf " + store)
    var count = 0
    every_history(store, List[String](), Graph(1), [[0]], 4, count)
    print("histories up to G5 checked:", count)

    # G6 of 0^w, then D on it under a small budget: an incomplete record.
    # The drawing layer reads the same records and gets the same graphs.
    var named: List[String] = ["0", "00", "011", "0110"]
    var fresh = history(named)
    var cached = history(named, store)
    for k in range(len(fresh)):
        assert_equal(fresh[k].size(), cached[k].size())
        for e in range(len(fresh[k].tail)):
            assert_equal(fresh[k].tail[e], cached[k].tail[e])
            assert_equal(fresh[k].head[e], cached[k].head[e])

    var roots: List[String] = ["0", "00", "000", "0000", "00000"]
    var h = history_graph(store, roots)
    assert_equal(h.graph.size(), 1189)
    assert_equal(edges(h.graph), 2115)
    var root = find_word(h.words, parse_word("000000"))
    var low = search(h.graph, root, budget=100_000)
    var more = search(h.graph, root, budget=1_000_000)
    assert_false(low.exact())
    var a = next_size(h.graph, low)
    var b = next_size(h.graph, more)
    var top = next_size(h.graph, low, upper=True)
    assert_true(a.nodes <= b.nodes and b.nodes <= top.nodes)
    print("G7 from small searches:", a.nodes, "to", top.nodes, "nodes")

    var deeper = roots.copy()
    deeper.append("000000")
    assert_equal(low.searched, 100_000)
    var text = encode(h.graph, deeper, low)
    var back = decode(text, h.graph, deeper)
    assert_equal(encode(h.graph, deeper, back), text)
    print("incomplete G6 record:", text.byte_length(), "bytes")

    # Merging never loses a length and never widens the upper bound.
    var both = low.copy()
    both.merge(more)
    assert_equal(next_size(h.graph, both).nodes, b.nodes)

    # An incomplete record is searched again only with a larger budget.
    var at = find_word(h.words, parse_word("000000"))
    var one = lengths_for(store, deeper, h.graph, at, budget=100_000)
    var two = lengths_for(store, deeper, h.graph, at, budget=10_000)
    var three = lengths_for(store, deeper, h.graph, at, budget=1_000_000)
    assert_equal(two.searched, one.searched)
    assert_equal(next_size(h.graph, two).nodes, a.nodes)
    assert_equal(next_size(h.graph, three).nodes, b.nodes)

    # Damaged or misplaced records are refused.
    assert_true(raises_on(String(text[byte = 0 : text.byte_length() - 40]), h.graph, deeper))
    assert_true(raises_on(text, h.graph, roots))
    assert_true(raises_on(text, Graph(3), deeper))

    # A history does not go past an incomplete record.
    var stopped = False
    try:
        deeper.append("0000000")
        _ = history_graph(store, deeper, budget=1000)
    except e:
        stopped = True
        print("refused:", e)
    assert_true(stopped)
    print("all checks passed")
