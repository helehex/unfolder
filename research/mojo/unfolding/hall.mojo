"""Independent sets with few neighbours, which bound the longest path.

If I is independent, a path has at most |N(I)| + 1 nodes of I, so a path through a graph on
m nodes has at most m - |I| + |N(I)| + 1 nodes. `hall_set` finds an I of largest |I| - |N(I)|
inside a node set, as the Hall violator (Konig) of a maximum matching in the bipartite double
cover; the set it returns is checked to be independent by `surplus`.
"""

from .graph import Graph


def _augment(g: Graph, inside: List[Bool], u: Int, mut seen: List[Bool], mut match_r: List[Int]) -> Bool:
    for w in g.adj[u]:
        if not inside[w] or seen[w]:
            continue
        seen[w] = True
        if match_r[w] < 0 or _augment(g, inside, match_r[w], seen, match_r):
            match_r[w] = u
            return True
    return False


def hall_set(g: Graph, inside: List[Bool]) -> List[Bool]:
    """The set I of the double cover's Hall violator, among the nodes `inside`."""
    var n = g.size()
    var match_r = List[Int](length=n, fill=-1)
    for v in range(n):
        if inside[v]:
            var seen = List[Bool](length=n, fill=False)
            _ = _augment(g, inside, v, seen, match_r)
    var match_l = List[Int](length=n, fill=-1)
    for w in range(n):
        if match_r[w] >= 0:
            match_l[match_r[w]] = w
    var in_i = List[Bool](length=n, fill=False)
    var reached = List[Bool](length=n, fill=False)
    var stack = List[Int]()
    for v in range(n):
        if inside[v] and match_l[v] < 0:
            in_i[v] = True
            stack.append(v)
    while len(stack) > 0:
        var u = stack.pop()
        for w in g.adj[u]:
            if inside[w] and not reached[w]:
                reached[w] = True
                var x = match_r[w]
                if x >= 0 and not in_i[x]:
                    in_i[x] = True
                    stack.append(x)
    return in_i^


def surplus(g: Graph, inside: List[Bool], in_i: List[Bool]) -> Tuple[Int, Int, Bool]:
    """(|I|, |N(I)| among `inside`, I is independent), counted directly."""
    var size_i = 0
    var independent = True
    var is_nbr = List[Bool](length=g.size(), fill=False)
    for v in range(g.size()):
        if in_i[v]:
            size_i += 1
            for w in g.adj[v]:
                if in_i[w]:
                    independent = False
                if inside[w]:
                    is_nbr[w] = True
    var size_n = 0
    for v in range(g.size()):
        if is_nbr[v]:
            size_n += 1
    return (size_i, size_n, independent)
