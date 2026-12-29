"""The merge of the total unfolding, column by column (docs/walks/join.md).

M_k is the set of labels of length k. Checks, for k <= 5:
- the arrows over a pair (v, w) of labels below are every other time from
  t(v) + 1 up to a top a(v, w);
- the times over v are an interval starting at t(v) + 1.
Then walks M_k itself from every root, for k <= 3, and iterates that step
alone from one vertex, W_1 = point, up to W_5. Also a graph, not from any
history, where the times over one vertex do skip.

Run: mojo run -I mojo experiments/join.mojo
"""

from unfolding.graph import Graph, unfold
from unfolding.total import Level, total_unfolding, time


def check(ok: Bool, what: String) raises:
    if not ok:
        raise Error("failed: " + what)


def prefix(word: List[Int]) -> List[Int]:
    var out = List[Int]()
    for i in range(len(word) - 1):
        out.append(word[i])
    return out^


def columns(below: Level, level: Level) raises:
    var P = below.size()
    var times = List[Dict[Int, Bool]]()
    for _ in range(P):
        times.append(Dict[Int, Bool]())
    for x in range(level.size()):
        times[below.find(prefix(level.words[x]))][time(level.words[x])] = True
    var top = 0
    for v in range(P):
        var t = time(below.words[v]) + 1
        var count = 0
        while t in times[v]:
            t += 1
            count += 1
        check(count == len(times[v]), "a column of nodes is an interval")
        top = max(top, t - 1)

    var pairs = Dict[String, List[Int]]()
    for e in range(len(level.tail)):
        ref a = level.words[level.tail[e]]
        var v = below.find(prefix(a))
        var w = below.find(prefix(level.words[level.head[e]]))
        var key = String(v, " ", w)
        if key not in pairs:
            pairs[key] = List[Int]()
        pairs[key].append(time(a))
    for entry in pairs.items():
        var v = Int(String(entry.key.split(" ")[0]))
        var low = time(below.words[v]) + 1
        var high = low
        for t in entry.value:
            check(t >= low and (t - low) % 2 == 0, "arrows every other time")
            high = max(high, t)
        check(len(entry.value) == (high - low) // 2 + 1, "no arrow missing")
    print(" nodes", level.size(), " arrows", len(level.tail),
          " pairs", len(pairs), " latest time", top)


struct Timed(Movable):
    """A graph whose nodes have a time, one apart along every arrow."""

    var time: List[Int]
    var tail: List[Int]
    var head: List[Int]

    def __init__(out self):
        self.time = List[Int]()
        self.tail = List[Int]()
        self.head = List[Int]()


def walk_all(m: Timed) raises -> Timed:
    """U(m, r) for every root r, each started one tick after r, merged by
    (end vertex, time). Checks the theorem on the result."""
    var n = len(m.time)
    var g = Graph(n)
    for e in range(len(m.tail)):
        g.add_edge(m.tail[e], m.head[e])
    var out = Timed()
    var index = Dict[String, Int]()
    var seen = Dict[String, Bool]()
    var over = List[Int]()  # the vertex of m under each node of out
    for r in range(n):
        var up = unfold(g, r)
        var here = List[Int]()
        for x in range(len(up.depth)):
            var t = m.time[r] + 1 + up.depth[x]
            var key = String(up.vertex[x], " ", t)
            if key not in index:
                index[key] = len(out.time)
                out.time.append(t)
                over.append(up.vertex[x])
            here.append(index[key])
        for x in range(len(up.depth)):
            for y in up.graph.adj[x]:
                if up.depth[y] == up.depth[x] + 1:
                    var key = String(here[x], " ", here[y])
                    if key not in seen:
                        seen[key] = True
                        out.tail.append(here[x])
                        out.head.append(here[y])

    var a = List[Int](length=n, fill=0)
    for e in range(len(out.tail)):
        var v = over[out.tail[e]]
        a[v] = max(a[v], out.time[out.tail[e]])
    var expected = 0
    for v in range(n):
        var near = g.adj[v].copy()
        near.append(v)
        for u in near:
            var t = m.time[v] + 1
            while t <= a[v]:
                var key = String(v, " ", t)
                var next = String(u, " ", t + 1)
                check(
                    key in index and next in index
                    and String(index[key], " ", index[next]) in seen,
                    "every other time, to every neighbour",
                )
                expected += 1
                t += 2
    check(expected == len(out.tail), "no other arrow")
    return out^


def timed(level: Level) -> Timed:
    var out = Timed()
    for word in level.words:
        out.time.append(time(word))
    out.tail = level.tail.copy()
    out.head = level.head.copy()
    return out^


def hole() raises:
    """A square with times 2, 1, 0, 1 and a vertex with time 3 on the first
    (docs/walks/join.md, section 4): over the first vertex, time 8 is skipped."""
    var times: List[Int] = [2, 1, 1, 0, 3]
    var g = Graph(5)
    g.add_edge(0, 1)
    g.add_edge(0, 2)
    g.add_edge(1, 3)
    g.add_edge(2, 3)
    g.add_edge(0, 4)
    var over = Dict[Int, Bool]()
    for r in range(5):
        var up = unfold(g, r)
        for x in range(len(up.depth)):
            if up.vertex[x] == 0:
                over[times[r] + 1 + up.depth[x]] = True
    for t in range(3, 10):
        check((t in over) == (t != 8), "square and pendant skip time 8 only")
    check(len(over) == 6, "no other time")
    print("square and pendant: times 3 to 7 and 9 over one vertex")


def report(name: String, g: Timed):
    var latest = 0
    for t in g.time:
        latest = max(latest, t)
    print(name, " nodes", len(g.time), " arrows", len(g.tail), " latest time", latest)


def main() raises:
    hole()
    var levels = total_unfolding(6)
    for k in range(1, 6):
        print("k =", k)
        columns(levels[k - 1], levels[k])
    for k in range(1, 4):
        report(String("walking M_", k, ":"), walk_all(timed(levels[k])))
    var w = timed(levels[0])
    for k in range(2, 6):
        w = walk_all(w)
        report(String("W_", k, ":"), w)
