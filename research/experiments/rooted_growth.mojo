"""The starting case of the rooted growth theorem (../docs/growth/rooted-growth.md).

The lattice L(M, H) has the nodes (i, y), 0 <= i <= M, 0 <= y <= H, i + y even,
and edges between (i, y) and (i +- 1, y +- 1). A "fat path" for (M, H) is a path
q_0 .. q_{M+1} with a window start a such that each q_i has paths from the root
of every length d in [a, a + H - 1] with the parity of dist(root, q_i). Dropping
q_0 if its parity is wrong, it gives L(M, H) inside U(G, root).

This program checks three facts, each from explicit self-avoiding paths:
  A. every history up to G5, and every root of G5, gives L(8, 4) in G6;
  B. L(8, 4), entered at any node, gives L(12, 8) one step later;
  C. L(12, 8), entered at any node, gives L(40, 24) one step later;
  D. L(40, 24), entered at any node, gives L(128, 64) one step later.
The searches are randomised but seeded. It also builds the paths of Lemma 2 for L(128, 64).
A success is a proof; a failure would
only mean that nothing was found. Run `mojo run experiments/rooted_growth.mojo`
from `research/`. Tested with Mojo 1.3.0.
"""


struct Random(Copyable, Movable):
    var state: UInt64

    def __init__(out self, seed: Int):
        self.state = UInt64(seed) * 0x9E3779B97F4A7C15 + 1

    def below(mut self, n: Int) -> Int:
        self.state ^= self.state << 13
        self.state ^= self.state >> 7
        self.state ^= self.state << 17
        return Int((self.state >> 11) % UInt64(n))


def distances(adj: List[List[Int]], root: Int) -> List[Int]:
    var dist = List[Int](length=len(adj), fill=-1)
    dist[root] = 0
    var queue: List[Int] = [root]
    var head = 0
    while head < len(queue):
        var u = queue[head]
        head += 1
        for w in adj[u]:
            if dist[w] < 0:
                dist[w] = dist[u] + 1
                queue.append(w)
    return dist^


def free_neighbours(adj: List[List[Int]], v: Int, ok: List[Bool]) -> Int:
    var total = 0
    for w in adj[v]:
        if ok[w]:
            total += 1
    return total


def walk(
    adj: List[List[Int]],
    v: Int,
    d: Int,
    warnsdorff: Bool,
    mut free: List[Bool],
    mut hit: List[Bool],
    mut budget: Int,
    mut rng: Random,
):
    """Depth-first search over self-avoiding paths, recording (end, length)."""
    hit[v * len(adj) + d] = True
    budget -= 1
    if budget <= 0:
        return
    var next = List[Int]()
    var key = List[Int]()
    for w in adj[v]:
        if free[w]:
            next.append(w)
            var k = rng.below(1024)
            if warnsdorff and rng.below(16) != 0:
                k += 1024 * free_neighbours(adj, w, free)
            key.append(k)
    for i in range(len(next)):
        var best = i
        for j in range(i + 1, len(next)):
            if key[j] < key[best]:
                best = j
        var w = next[best]
        next[best] = next[i]
        key[best] = key[i]
        free[w] = False
        walk(adj, w, d + 1, warnsdorff, free, hit, budget, rng)
        free[w] = True
        if budget <= 0:
            return


def long_path(
    adj: List[List[Int]], inside: List[Bool], target: Int, mut rng: Random
) -> List[Int]:
    """A path with `target` edges among the nodes `inside`, or an empty list.

    Grows the path towards nodes with few free neighbours, and backs up a
    random distance when stuck.
    """
    var members = List[Int]()
    for v in range(len(adj)):
        if inside[v]:
            members.append(v)
    if len(members) <= target:
        return List[Int]()
    for _ in range(6):
        var free = inside.copy()
        var path: List[Int] = [members[rng.below(len(members))]]
        free[path[0]] = False
        for _ in range(40 * len(members)):
            var end = path[len(path) - 1]
            var best = -1
            var best_key = 1 << 30
            for w in adj[end]:
                if free[w]:
                    var f = free_neighbours(adj, w, free)
                    var k = 1000 * (f if f > 0 else 100) + rng.below(1500)
                    if k < best_key:
                        best = w
                        best_key = k
            if best >= 0:
                path.append(best)
                free[best] = False
                if len(path) > target:
                    return path^
            else:
                var back = 1 + rng.below(max(1, len(path) // 4))
                for _ in range(back):
                    if len(path) > 1:
                        free[path.pop()] = True
    return List[Int]()


def has_fat_path(
    adj: List[List[Int]], root: Int, m: Int, h: Int, seed: Int, tries: Int = 4000
) raises -> Bool:
    """True if a fat path for (m, h) is found in (adj, root)."""
    var n = len(adj)
    var rng = Random(seed)
    var dist = distances(adj, root)
    var hit = List[Bool](length=n * n, fill=False)
    var free = List[Bool](length=n, fill=True)
    free[root] = False
    for attempt in range(1, tries + 1):
        var budget = 40 * n
        walk(adj, root, 0, attempt % 2 == 0, free, hit, budget, rng)
        if attempt % 20 != 0:
            continue
        for a in range(0, n - h):
            var inside = List[Bool](length=n, fill=False)
            for v in range(n):
                var d = a + (dist[v] + a) % 2
                while d < a + h and hit[v * n + d]:
                    d += 2
                inside[v] = d >= a + h
            var path = long_path(adj, inside, m + 1, rng)
            if len(path) > 0:
                check_path(adj, path, m + 1)
                return True
    return False


def check_path(adj: List[List[Int]], path: List[Int], edges: Int) raises:
    var used = List[Bool](length=len(adj), fill=False)
    for i in range(len(path)):
        if used[path[i]]:
            raise Error("repeated vertex")
        used[path[i]] = True
        if i > 0:
            var joined = False
            for w in adj[path[i - 1]]:
                joined = joined or w == path[i]
            if not joined:
                raise Error("not an edge")
    if len(path) != edges + 1:
        raise Error("wrong length")


def all_paths(
    adj: List[List[Int]],
    v: Int,
    d: Int,
    mut free: List[Bool],
    mut hit: List[Bool],
):
    hit[v * len(adj) + d] = True
    for w in adj[v]:
        if free[w]:
            free[w] = False
            all_paths(adj, w, d + 1, free, hit)
            free[w] = True


def unfold(adj: List[List[Int]], root: Int) -> List[List[Int]]:
    """U(G, root), by enumerating every path. Node 0 is the origin."""
    var n = len(adj)
    var hit = List[Bool](length=n * n, fill=False)
    var free = List[Bool](length=n, fill=True)
    free[root] = False
    all_paths(adj, root, 0, free, hit)

    var index = List[Int](length=n * (n + 1), fill=-1)
    var out = List[List[Int]]()

    def node(v: Int, d: Int) {mut index, mut out, imm n} -> Int:
        var key = d * n + v
        if index[key] < 0:
            index[key] = len(out)
            out.append(List[Int]())
        return index[key]

    _ = node(root, 0)
    for u in range(n):
        for d in range(n):
            if not hit[u * n + d]:
                continue
            var ends = adj[u].copy()
            ends.append(u)
            for w in ends:
                var a = node(u, d)
                var b = node(w, d + 1)
                out[a].append(b)
                out[b].append(a)
    return out^


def lattice(m: Int, h: Int) -> List[List[Int]]:
    var index = List[Int](length=(m + 1) * (h + 1), fill=-1)
    var count = 0
    for i in range(m + 1):
        for y in range(h + 1):
            if (i + y) % 2 == 0:
                index[i * (h + 1) + y] = count
                count += 1
    var adj = List[List[Int]]()
    for i in range(m + 1):
        for y in range(h + 1):
            if (i + y) % 2 != 0:
                continue
            var row = List[Int]()
            for di in [-1, 1]:
                for dy in [-1, 1]:
                    if 0 <= i + di <= m and 0 <= y + dy <= h:
                        row.append(index[(i + di) * (h + 1) + y + dy])
            adj.append(row^)
    return adj^


def every_history(
    g: List[List[Int]], k: Int, seed: Int, mut pairs: Int, mut failed: Int
) raises:
    """Fact A, over every sequence of roots."""
    for r in range(len(g)):
        if k < 5:
            every_history(unfold(g, r), k + 1, seed, pairs, failed)
        else:
            pairs += 1
            if not has_fat_path(g, r, 8, 4, seed + pairs):
                failed += 1


def check_lattice(m: Int, h: Int, to_m: Int, to_h: Int) raises:
    """Entries up to symmetry: the two reflections keep L(m, h), m and h even.
    """
    var adj = lattice(m, h)
    var node = 0
    var entries = 0
    var failed = 0
    for i in range(m + 1):
        for y in range(h + 1):
            if (i + y) % 2 != 0:
                continue
            if i <= m // 2 and y <= h // 2:
                entries += 1
                if not has_fat_path(adj, node, to_m, to_h, node + 1):
                    failed += 1
                    print("  nothing found from entry", i, y)
            node += 1
    print(
        String("L(", m, ", ", h, ") -> L(", to_m, ", ", to_h, "):"),
        entries,
        "entries,",
        failed,
        "without a fat path",
    )


def teeth(depth: List[Int]) -> List[Tuple[Int, Int]]:
    """Lemma 1: a path from (0, 0) to (4n, 0) with one tooth per depth."""
    var path: List[Tuple[Int, Int]] = [(0, 0)]
    for j in range(len(depth)):
        var c = 4 * j
        var t = depth[j]
        for y in range(1, t + 1):
            path.append((c + y % 2, y))
        path.append((c + 1 + t % 2, t + 1))
        for y in range(t, 0, -1):
            path.append((c + 2 + y % 2, y))
        path.append((c + 4, 0))
    return path^


def check_squaring(x: Int) raises:
    """Lemma 2 for L(64x, 32x): build the paths it promises and check each one.
    """
    var h = 16 * x
    var n = 2 * x
    var m = 4 * h
    var entries = 0
    var paths = 0
    var full = List[Int](length=n, fill=h - 1)
    var target = teeth(full)
    if len(target) != 2 * n * h + 1:
        raise Error("target path has the wrong length")
    var low = 8 * n + h
    var high = 2 * n * h + h
    var used = List[Int](length=(m + 1) * (2 * h + 1), fill=0)
    var stamp = 0
    for i0 in range(m + 1):
        for y0 in range(2 * h + 1):
            if (i0 + y0) % 2 != 0:
                continue
            entries += 1
            var mirrored = i0 > m // 2
            var down = y0 + h <= 2 * h
            var s = m - i0 if mirrored else i0
            for k in range(0, len(target), 7):
                var i = target[k][0] + 4 * n + h
                var y = target[k][1]
                var delta = i - 4 * n
                var parity = (low + i) % 2
                var ends: List[Int] = [
                    low + parity,
                    high - (high - low - parity) % 2,
                ]
                for d in ends:
                    var extra = (d - delta - 4 * n) // 2
                    var depth = List[Int]()
                    for _ in range(n):
                        var e = min(extra, h - 2)
                        depth.append(1 + e)
                        extra -= e
                    var path = teeth(depth)
                    for step in range(1, delta + 1):
                        var row = step
                        if step > y:
                            var other = y + 1 if y < h else y - 1
                            row = y if (step - y) % 2 == 0 else other
                        path.append((4 * n + step, row))
                    stamp += 1
                    var before = (-1, -1)
                    for q in path:
                        var column = m - (s + q[0]) if mirrored else s + q[0]
                        var level = y0 + q[1] if down else y0 - q[1]
                        if not (0 <= column <= m and 0 <= level <= 2 * h):
                            raise Error("left the lattice")
                        var key = column * (2 * h + 1) + level
                        if used[key] == stamp:
                            raise Error("repeated node")
                        used[key] = stamp
                        if before[0] < 0:
                            if column != i0 or level != y0:
                                raise Error("wrong start")
                        elif (
                            abs(column - before[0]) != 1
                            or abs(level - before[1]) != 1
                        ):
                            raise Error("not an edge")
                        before = (column, level)
                    if len(path) != d + 1:
                        raise Error("wrong length")
                    paths += 1
    print("Lemma 2 at x =", x, ":", entries, "entries,", paths, "paths checked")


def main() raises:
    var point: List[List[Int]] = [List[Int]()]
    var pairs = 0
    var failed = 0
    every_history(point, 1, 0, pairs, failed)
    print("A. (G5, root) pairs:", pairs, " without L(8, 4):", failed)
    check_lattice(8, 4, 12, 8)
    check_lattice(12, 8, 40, 24)
    check_lattice(40, 24, 128, 64)
    check_squaring(2)
