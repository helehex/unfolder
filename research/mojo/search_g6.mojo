"""Search G6 of the history 0^w for path lengths.

    mojo run -I mojo mojo/search_g6.mojo SECONDS CLIMB SEED OUT PATHFILE...   (from research/)

PATHFILEs are witness paths: witnesses/*.txt (depth words) or OUT.paths from an
earlier run (node numbers). A .goals file has "node length" lines: the
bounds worth reaching. The search restarts from the former and improves on
the latter. SECONDS is the budget of each filling phase, CLIMB of the phase that
raises the longest length at each node.
Writes to OUT one line per node: its depth word, then every length found.
"""

from std.sys import argv
from std.time import perf_counter_ns

from unfolding.graph import Graph, unfold
from unfolding.lengths import compose
from unfolding.symmetry import lift_generators, symmetry
from unfolding.witness import Search


def stationary(steps: Int, mut words: List[String]) raises -> Tuple[Graph, Int]:
    """(G_steps, r) of 0^w, filling words[i] with the depth word of node i."""
    var g = Graph(1)
    var r = 0
    words = ["0"]
    for _ in range(steps - 1):
        var u = unfold(g, r)
        var next = List[String]()
        for i in range(u.graph.size()):
            next.append(words[u.vertex[i]] + "." + String(u.depth[i]))
        for i in range(u.graph.size()):
            if u.vertex[i] == r and u.depth[i] == 0:
                r = i
                break
        words = next^
        g = u.graph.copy()
    return (g^, r)


def read_path(name: String, ids: Dict[String, Int]) raises -> List[Int]:
    var out = List[Int]()
    with open(name, "r") as f:
        for line in f.read().split("\n"):
            var word = String(line.strip())
            if word.byte_length() > 0 and not word.startswith("#"):
                out.append(ids[word])
    return out^


def distances(g: Graph, r: Int) -> List[Int]:
    var dist = List[Int](length=g.size(), fill=-1)
    dist[r] = 0
    var queue: List[Int] = [r]
    var head = 0
    while head < len(queue):
        var u = queue[head]
        head += 1
        for w in g.adj[u]:
            if dist[w] < 0:
                dist[w] = dist[u] + 1
                queue.append(w)
    return dist^


def read_paths(name: String, search_words: Dict[String, Int]) raises -> List[List[Int]]:
    """A .paths file: one path per line, node numbers in colex order."""
    var out = List[List[Int]]()
    with open(name, "r") as f:
        for line in f.read().split("\n"):
            var path = List[Int]()
            for item in line.split(" "):
                var text = String(item.strip())
                if text:
                    path.append(atol(text))
            if path:
                out.append(path^)
    return out^


def main() raises:
    var args = argv()
    var seconds = atol(args[1])
    var climbing = atol(args[2])
    var seed = atol(args[3])
    var target = String(args[4])

    var words = List[String]()
    var built = stationary(6, words)
    ref g = built[0]
    var r = built[1]
    var n = g.size()
    var ids = Dict[String, Int]()
    for i in range(n):
        ids[words[i]] = i
    var seeds = List[List[Int]]()
    var saved = List[List[Int]]()
    var goal = List[Int](length=n, fill=-1)
    for k in range(5, len(args)):
        var name = String(args[k])
        if name.endswith(".goals"):
            for row in read_paths(name, ids):
                goal[row[0]] = row[1]
        elif name.endswith(".paths"):
            for p in read_paths(name, ids):
                saved.append(p.copy())
        else:
            seeds.append(read_path(name, ids))

    var search = Search(g.copy(), r, seed)
    for s in seeds:
        search.load(s, len(s))
    for p in saved:
        search.load(p, len(p))
    var dist = distances(g, r)
    var t0 = perf_counter_ns()
    var round = 0
    while perf_counter_ns() - t0 < seconds * 1_000_000_000:
        if round % 4 == 0:
            # Restart from a random prefix of a seed, so every length gets its
            # turn, and let the local moves work on it.
            ref s = seeds[search.rng.below(len(seeds))]
            var keep = len(s) if round % 8 == 0 else 1 + search.rng.below(len(s))
            search.load(s, keep)
            var span = 4 << search.rng.below(7)
            search.run(100_000, span, 4 * span)
        else:
            search.walk(r, dist, 200_000, round % 4 - 1)
        round += 1

    # Raise the longest length at each vertex: start from a long path that ends
    # at or next to the lagging vertex, and only ever lengthen it.
    var climb = perf_counter_ns()
    var turn = 0
    while perf_counter_ns() - climb < climbing * 1_000_000_000:
        var v = search.rng.below(n)
        # Prefer a vertex whose longest path is still short of its goal.
        for _ in range(200):
            if len(search.ends[v]) - 1 < goal[v]:
                break
            v = search.rng.below(n)
        var from_v = v
        if turn % 2 == 0 and g.adj[v]:
            from_v = g.adj[v][search.rng.below(len(g.adj[v]))]
        var start = search.ends[from_v].copy()
        if turn % 3 == 0:
            start = search.best.copy()
        elif turn % 3 == 1:
            start = search.ends[search.rng.below(n)].copy()
        if start:
            search.load(start, len(start))
            var span = 4 << search.rng.below(6)
            search.run(20_000, span, 4 * span, False)
        turn += 1
    var short = 0
    for v in range(n):
        short += 1 if len(search.ends[v]) < 440 else 0
    print("climbs", turn, "longest", len(search.best) - 1, "ends below 440:", short, flush=True)

    # Fill lengths at one vertex at a time, holding the end of the path there.
    for sweep in range(6):
        var held = perf_counter_ns()
        var open = 0
        for v in range(n):
            var top = search.found.largest(v)
            var lowest = -1
            for d in range(dist[v], top, 2):
                if not search.found.has(v, d):
                    lowest = d
                    break
            if lowest >= 0:
                open += 1
                if perf_counter_ns() - held < seconds * 1_000_000_000:
                    search.hold(v, lowest, 3000 << sweep)
        print("sweep", sweep, "vertices with a gap", open, flush=True)

    # Aim at what is still missing below the longest length found at each node.
    var missing = 0
    var aimed = perf_counter_ns()
    for v in range(n):
        var top = search.found.largest(v)
        for d in range(dist[v], top, 2):
            if search.found.has(v, d):
                continue
            var ok = perf_counter_ns() - aimed > seconds * 1_000_000_000
            for _ in range(20):
                if ok:
                    break
                ok = search.aim(r, v, d, 20_000)
            if not search.found.has(v, d):
                missing += 1
    # Small blocks hang off the main one: compose them exactly.
    compose(g, r, search.found, 16)
    print("still missing after aiming", missing)

    # The image of a path under an automorphism of (G, r) is a path: keep the
    # longest one known at every end.
    var colours = List[Int](length=n, fill=0)
    colours[r] = 1
    var generators = lift_generators(symmetry(g, colours))
    var moved = True
    while moved:
        moved = False
        for p in generators:
            for v in range(n):
                if len(search.ends[v]) > len(search.ends[p[v]]):
                    var image = List[Int]()
                    for u in search.ends[v]:
                        image.append(p[u])
                    search.ends[p[v]] = image^
                    moved = True

    with open(target + ".paths", "w") as f:
        for v in range(n):
            var line = String("")
            for u in search.ends[v]:
                line += String(u) + " "
            if line:
                f.write(line + "\n")

    # D is invariant under automorphisms of (G, r), so share lengths along orbits.
    var changed = True
    while changed:
        changed = False
        for p in generators:
            for v in range(n):
                var w = p[v]
                for k in range(search.found.words):
                    var i = v * search.found.words + k
                    var j = w * search.found.words + k
                    var both = search.found.bits[i] | search.found.bits[j]
                    if both != search.found.bits[j]:
                        search.found.bits[j] = both
                        changed = True

    var holes = 0
    for v in range(n):
        for d in range(dist[v], search.found.largest(v), 2):
            holes += 0 if search.found.has(v, d) else 1
    print("lengths missing below the longest found:", holes)

    with open(target, "w") as f:
        for v in range(n):
            var line = words[v]
            for d in range(n):
                if search.found.has(v, d):
                    line += " " + String(d)
            f.write(line + "\n")
    print("rounds", round, "longest", len(search.best) - 1, "generators", len(generators))
    with open(target + ".best", "w") as f:
        for v in search.best:
            f.write(words[v] + "\n")
