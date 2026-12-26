"""Figures for docs/limit.md. Run from research/: python3 archive/scripts/limit_figs.py"""
INK, ORANGE, BLUE, PURPLE, GREEN = "#848a93", "#d2691e", "#2f81f7", "#a371f7", "#2da44e"
OUT = "figures/limit/"


def step(A, lab, root, R):
    """Ball of radius R of U(G, root). lab[v] is the depth word of v."""
    D = [set() for _ in A]
    used = set()

    def walk(v, d):
        D[v].add(d)
        if d == R - 1:
            return
        used.add(v)
        for w in A[v]:
            if w not in used:
                walk(w, d + 1)
        used.discard(v)

    walk(root, 0)
    N = [set() for _ in A]
    N[root].add(0)
    for v in range(len(A)):
        for d in D[v]:
            for w in [v] + A[v]:
                N[w].add(d + 1)
    nodes = [(v, d) for d in range(R + 1) for v in range(len(A)) if d in N[v]]
    idx = {p: i for i, p in enumerate(nodes)}
    B = [[] for _ in nodes]
    for v in range(len(A)):
        for d in D[v]:
            if d < R:
                for w in [v] + A[v]:
                    a, b = idx[v, d], idx[w, d + 1]
                    B[a].append(b)
                    B[b].append(a)
    return B, [lab[v] + (d,) for v, d in nodes], idx[root, 1], nodes


def ball(radius):
    """Ball of the limit graph: A, labels, root, (previous vertex, depth), D."""
    A, lab, root = [[]], [()], 0
    for R in range(1, radius + 2):
        A, lab, root, nodes = step(A, lab, root, R)
    keep = [i for i, p in enumerate(nodes) if p[1] <= radius]
    new = {i: k for k, i in enumerate(keep)}
    B = [[new[w] for w in A[i] if w in new] for i in keep]
    return B, [lab[i] for i in keep], new[root], [nodes[i] for i in keep]


def lengths(A, root, limit):
    D = [set() for _ in A]
    used = set()

    def walk(v, d):
        D[v].add(d)
        if d == limit:
            return
        used.add(v)
        for w in A[v]:
            if w not in used:
                walk(w, d + 1)
        used.discard(v)

    walk(root, 0)
    return D


def svg(name, w, h, body):
    head = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
            f'viewBox="0 0 {w} {h}" font-family="sans-serif" font-size="13">\n')
    defs = "".join(
        f'<marker id="a{c[1:]}" viewBox="0 0 8 8" refX="7" refY="4" markerWidth="7" '
        f'markerHeight="7" orient="auto"><path d="M0,0L8,4L0,8z" fill="{c}"/></marker>'
        for c in (INK, ORANGE, BLUE))
    open(OUT + name, "w").write(head + "<defs>" + defs + "</defs>\n" + "\n".join(body) + "\n</svg>\n")


def text(x, y, s, c=INK, anchor="middle", size=13):
    return f'<text x="{x}" y="{y}" fill="{c}" text-anchor="{anchor}" font-size="{size}">{s}</text>'


def node(p, c=INK, r=5, w=1.4):
    return f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="{r}" fill="none" stroke="{c}" stroke-width="{w}"/>'


def arrow(p, q, c=INK, w=1.2, r=6, op=1.0):
    dx, dy = q[0] - p[0], q[1] - p[1]
    n = (dx * dx + dy * dy) ** 0.5
    x1, y1 = p[0] + dx * r / n, p[1] + dy * r / n
    x2, y2 = q[0] - dx * r / n, q[1] - dy * r / n
    return (f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{c}" '
            f'stroke-width="{w}" opacity="{op}" marker-end="url(#a{c[1:]})"/>')


def birth_order(lab, a, b):
    """Birth arrow: the first coordinate that differs increases."""
    return (a, b) if lab[a] < lab[b] else (b, a)


def whole(radius=6):
    A, lab, root, at = ball(radius)
    cols = sorted({v for v, d in at})
    pos = [(60 + 26 * cols.index(v), 40 + 85 * d) for v, d in at]
    # The copy of the ball of radius - 1: the first node over each vertex.
    first = {}
    for i, (v, d) in enumerate(at):
        first.setdefault(v, i)
    copy = set(first.values())
    body = [text(20, 44 + 85 * d, d) for d in range(radius + 1)]
    for a in range(len(A)):
        for b in A[a]:
            if a < b:
                p, q = birth_order(lab, a, b)
                o = a in copy and b in copy
                body.append(arrow(pos[p], pos[q], ORANGE if o else INK, 1.6 if o else 0.9, op=1 if o else 0.65))
    body += [node(p) for p in pos]
    body.append(node(pos[root], PURPLE, 10, 2.5))
    W = 90 + 26 * (len(cols) - 1)
    body.append(text(W / 2, 40 + 85 * radius + 34,
                     "depth down, previous vertex across (colex). Orange: the copy, one depth "
                     "down. Ring: the next root."))
    svg("ball.svg", W, 40 + 85 * radius + 52, body)


def seed():
    A, lab, root, at = ball(7)
    D = lengths(A, root, 7)
    dist = [min(d) if d else 99 for d in D]
    gate = next(v for v in range(len(A)) if dist[v] == 4 and len(A[v]) == 8)
    side, stack = {root, gate}, [root]
    while stack:
        v = stack.pop()
        for w in A[v]:
            if w not in side:
                side.add(w)
                stack.append(w)
    for v in A[gate]:  # pendant vertices of the gateway, on the finite side
        if len(A[v]) == 1:
            side.add(v)
    assert len(side) == 15
    levels = {}
    for v in sorted(side):
        levels.setdefault(dist[v], []).append(v)
    pos = {}
    for t in sorted(levels):
        vs = sorted(levels[t], key=lambda v: (sum(pos[u][0] for u in A[v] if u in pos)
                                             / max(1, sum(u in pos for u in A[v])), v))
        for k, v in enumerate(vs):
            pos[v] = (380 + (k - (len(vs) - 1) / 2) * 110, 40 + 80 * t)
    body = [text(30, 44 + 80 * t, t) for t in levels]
    body.append(text(30, 20, "t"))
    for a in side:
        for b in A[a]:
            if b in side and dist[b] == dist[a] + 1:
                body.append(arrow(pos[a], pos[b]))
    for v in side:
        c = PURPLE if v == gate else INK
        body.append(node(pos[v], c, 6, 2.5 if v == gate else 1.4))
        body.append(text(pos[v][0] + 11, pos[v][1] + 4, ",".join(map(str, sorted(D[v]))), c, "start"))
    gx, gy = pos[gate]
    for k in range(5):
        body.append(arrow((gx, gy), (gx - 120 + 60 * k, gy + 120), BLUE))
    body.append(text(gx, gy + 140, "everything else (infinite)", BLUE))
    body.append(text(gx - 14, gy + 4, "gateway", PURPLE, "end"))
    body.append(text(380, 560, "Labels: all path lengths from the next root (t = 0). "
                     "Arrows point away from it."))
    svg("seed.svg", 780, 575, body)


def detour():
    X = lambda i: 110 + 105 * i
    Y = lambda d: 120 + 70 * d
    body = [text(20, 18, "In X: a path, with a free neighbour y at x1 and at x3", anchor="start")]
    for i in range(5):
        body.append(node((X(i), 50)))
        body.append(text(X(i), 82, f"x{i}"))
        if i < 4:
            body.append(arrow((X(i), 50), (X(i + 1), 50)))
    for i in (1, 3):
        body.append(node((X(i) + 45, 28)))
        body.append(arrow((X(i), 50), (X(i) + 45, 28), BLUE))
        body.append(text(X(i) + 58, 32, "y", BLUE, "start"))
    body.append(text(20, 105, "In U(X): the same path takes two extra steps at each", anchor="start"))
    for d in range(7):
        body.append(text(40, Y(d) + 24, d))
    walk = [("x0", 0, 0), ("x1", 1, 1), ("y", 1.45, 2), ("x1", 1, 3), ("x2", 2, 2),
            ("x3", 3, 3), ("y", 3.45, 4), ("x3", 3, 5), ("x4", 4, 4)]
    P = [(X(i), Y(d) + 20) for _, i, d in walk]
    for k in range(len(P) - 1):
        extra = k in (1, 2, 5, 6)
        body.append(arrow(P[k], P[k + 1], BLUE if extra else ORANGE, 1.8, 7))
    for (name, i, d), p in zip(walk, P):
        body.append(node(p, INK, 6))
        body.append(text(p[0] - 11, p[1] + 4, f"({name},{d})", anchor="end", size=12))
    body.append(text(300, 590, "Length 4 + 2·2 = 8, ending at (x4, 4)."))
    svg("detour.svg", 600, 605, body)


def delays():
    A = [1, 2, 3, 5, 9, 15, 27, 55, 108, 210, 421, 841, 1683, 3365]
    B, lab, root, at = ball(13)
    seen = {}
    prev = ball(12)
    depth_of = [d for _, d in prev[3]]
    for v, n in at:
        # v is a vertex of the previous ball, at distance t from its root
        t = 0 if v == prev[2] else depth_of[v] + 1
        seen[n, n - t] = seen.get((n, n - t), 0) + 1
    cw, ch = 62, 30
    body = [text(360, 18, "Nodes at depth n of the limit graph, split by delay δ = n − t")]
    body += [text(70 + cw * d, 45, f"δ={d}") for d in range(9)]
    body.append(text(70 + cw * 9, 45, "total"))
    for n in range(14):
        y = 70 + ch * n
        body.append(text(20, y + 4, n))
        for d in range(9):
            if (n, d) not in seen:
                continue
            x, t = 70 + cw * d, n - d
            full = n - 1 - d >= 0 and seen[n, d] == (A[n - 1 - d] if n - 1 - d != 1 else 1)
            c = BLUE if full and t >= 5 and d <= t - 5 else (GREEN if full else ORANGE)
            if n - 1 - d < 0:
                c = INK  # the next root and its own two walks
            body.append(f'<rect x="{x-28}" y="{y-12}" width="56" height="24" rx="4" fill="none" stroke="{c}" stroke-width="1.4"/>')
            body.append(text(x, y + 4, seen[n, d]))
        body.append(text(70 + cw * 9, y + 4, A[n]))
    y = 70 + ch * 14 + 10
    body.append(text(20, y, "blue: proved equal to a(n−1−δ)    green: equal, seen only    orange: fewer    grey: start-up",
                     anchor="start"))
    svg("delays.svg", 660, y + 16, body)


def spring(radius=8):
    import networkx as nx

    A, lab, root, at = ball(radius)
    G = nx.Graph([(a, b) for a in range(len(A)) for b in A[a] if a < b])
    P = nx.spring_layout(G, seed=3, iterations=600, k=1.6 / len(A) ** 0.5)
    xs, ys = [x for x, _ in P.values()], [y for _, y in P.values()]
    k = 820 / (max(ys) - min(ys))
    W = max(620, int(k * (max(xs) - min(xs))) + 60)
    mid = (max(xs) + min(xs)) / 2
    P = {v: (W / 2 + k * (x - mid), 20 + k * (y - min(ys))) for v, (x, y) in P.items()}
    depth = [len_d for _, len_d in at]
    colours = [INK, PURPLE, PURPLE, PURPLE, PURPLE, BLUE, GREEN, ORANGE, ORANGE]
    body = []
    for a, b in G.edges():
        (x1, y1), (x2, y2) = P[a], P[b]
        c = colours[max(depth[a], depth[b])]
        body.append(f'<line x1="{x1:.1f}" y1="{y1:.1f}" x2="{x2:.1f}" y2="{y2:.1f}" stroke="{c}" stroke-width="0.8" opacity="0.6"/>')
    body += [node(P[v], colours[depth[v]], 2.2 if v != root else 9, 1.2 if v != root else 2.5) for v in G]
    body.append(text(W / 2, 875, f"Ball of radius {radius}. Spring layout (not canonical); colour shows depth. Ring: the next root."))
    for k, (c, s) in enumerate([(INK, "depth 0"), (PURPLE, "1–4"), (BLUE, "5"), (GREEN, "6"), (ORANGE, "7–8")]):
        body.append(text(W / 2 - 150 + 75 * k, 900, s, c))
    svg("spring.svg", W, 915, body)


def uturn(d=6, D=10):
    """Down one path, up its copy that runs two steps ahead."""
    X = lambda i: 70 + 62 * i
    Y = lambda k: 140 + 44 * (k - 6)
    body = [text(20, 24, "A longer path to the same node: go down the late copy, come back up the early one",
                 anchor="start", size=14)]
    body += [text(X(i), 58, f"q{i}", size=12) for i in range(4, D + 1)]
    body += [text(24, Y(k) + 4, k) for k in range(6, D + 2)]
    body.append(text(24, 58, "depth", size=12))
    down = [(X(j - 2), Y(j)) for j in range(6, D + 1)]
    turn = (X(D - 1), Y(D + 1))
    up = [(X(j), Y(j)) for j in range(D, d - 1, -1)]
    start = (X(4) - 62, Y(6) - 46)
    body.append(arrow(start, down[0], ORANGE, 2.2, 7))
    body.append(text(start[0] - 4, start[1] - 10, "from ℓ, two steps late", ORANGE, "start"))
    path = down + [turn]
    body += [arrow(p, q, ORANGE, 2.2, 7) for p, q in zip(path, path[1:])]
    path = [turn] + up
    body += [arrow(p, q, BLUE, 2.2, 7) for p, q in zip(path, path[1:])]
    body += [node(p, INK, 6) for p in down + [turn] + up]
    body.append(node(up[-1], PURPLE, 11, 2.5))
    body.append(text(up[-1][0] + 16, up[-1][1] + 4, f"the target (q{d}, {d})", PURPLE, "start"))
    body.append(text(turn[0] + 14, turn[1] + 5, "turn", anchor="start"))
    y = Y(D + 1) + 45
    body.append(text(20, y, "Orange is at (q(j−2), j), blue at (q(j), j): two columns apart at every depth, so they never meet.",
                     anchor="start"))
    body.append(text(20, y + 20, "Turning deeper makes the path as long as you like, in steps of 2.", anchor="start"))
    svg("uturn.svg", 760, y + 34, body)


uturn()
whole()
spring()
seed()
detour()
delays()
