"""Check an upper-bound certificate, sharing no code with the program that made it.

The certificate lists valid linear inequalities with integer multipliers. This
file rebuilds each inequality from its description, so only the multipliers and
the choice of sets come from outside, and any choice gives a true bound.

Variables: x[e] for the edges of the block and for one edge (v, T) per vertex
v != root, and y[v]. A path from the root ending at a vertex t satisfies

    ["node", v]          x(delta(v)) - 2 y[v]  = 0          v not the root, not T
    ["end", t]           x(delta(t))           = 1          t the root or T
    ["connect", S, w]    x(delta(S)) - 2 y[w] >= 0          w in S; root, T outside S
    ["twin", a, b]       y[a] - y[b] >= 0                 a, b with the same neighbours,
                         neither root nor target: swap them in any path that breaks it
    ["parity", S, F]     x(delta(S) - F) - x(F) >= 1 - |F| - [the closing edge
                         T-root crosses S and is not in F],  |F| + [it is in F] odd

where parity counts the path closed into a cycle by an edge T-root. Every x and y
lies in [0, 1], and x[(v, T)] = 0 unless v is an allowed end.
"""


def check_tree(edges, root, target, K, tree, fixed=()):
    """A certificate with case splits. `tree` is ["leaf", rows] or
    ["split", variable, tree for variable = 0, tree for variable = 1], where the
    variable is ["x", u, v] or ["y", v]. Every variable of a path is 0 or 1, so
    the larger bound of the two cases covers all paths."""
    if tree[0] == "leaf":
        return check(edges, root, target, (K, tree[1]), fixed)
    _, var, zero, one = tree
    key = frozenset(var[1:]) if var[0] == "x" else ("y", var[1])
    return max(check_tree(edges, root, target, K, zero, (*fixed, (key, 0))),
               check_tree(edges, root, target, K, one, (*fixed, (key, 1))))


def check(edges, root, target, certificate, fixed=()):
    """The bound proved for the longest path from `root` to `target` (None: to
    anywhere). `edges` are the block's edges; `certificate` = (K, rows), each row
    a description followed by its multiplier."""
    K, rows = certificate
    nodes = {v for e in edges for v in e}
    assert root in nodes and (target is None or target in nodes)
    E = [frozenset(e) for e in edges] + [frozenset((v, "T")) for v in nodes if v != root]
    assert len(set(E)) == len(E) and all(len(e) == 2 for e in E)
    incident = {v: [e for e in E if v in e] for v in nodes | {"T"}}

    def delta(S):
        return {e for v in S for e in incident[v] if len(e & S) == 1}

    reduced = {e: K * ("T" not in e) for e in E}  # K times the objective
    reduced.update({("y", v): 0 for v in nodes})
    total = 0
    for row in rows:
        kind, mult = row[0], row[-1]
        assert isinstance(mult, int)
        if kind == "node":
            v = row[1]
            assert v != root and v in nodes
            coeffs, rhs = {e: 1 for e in incident[v]}, 0
            coeffs["y", v] = -2
        elif kind == "end":
            assert row[1] in (root, "T")
            coeffs, rhs = {e: 1 for e in incident[row[1]]}, 1
        elif kind == "connect":
            S, w = set(row[1]), row[2]
            assert mult >= 0 and w in S and S <= nodes and root not in S
            coeffs, rhs = {e: 1 for e in delta(S)}, 0
            coeffs["y", w] = -2
        elif kind == "twin":
            a, b = row[1], row[2]
            near = [{e - {v} for e in incident[v] if "T" not in e} for v in (a, b)]
            assert mult >= 0 and a != b and near[0] == near[1]
            assert not {a, b} & {root, target} and target is not None
            coeffs, rhs = {("y", a): 1, ("y", b): -1}, 0
        else:
            assert kind == "parity" and mult >= 0
            S, F = set(row[1]), {frozenset(e) for e in row[2]}
            assert S <= nodes | {"T"}
            closing = frozenset(("closing",))
            F_closing = closing in F
            F = F - {closing}
            cut = delta(S)
            crosses = (root in S) != ("T" in S)
            assert F <= cut and (crosses or not F_closing)
            assert (len(F) + F_closing) % 2 == 1
            coeffs = {e: -1 if e in F else 1 for e in cut}
            rhs = 1 - len(F) - int(crosses and not F_closing)
        for key, a in coeffs.items():
            # max c.x <= c.x + lam (C x - d)  for a cut,  + pi (b - A x)  otherwise
            reduced[key] += mult * a if kind in ("connect", "parity", "twin") else -mult * a
        total += -mult * rhs if kind in ("connect", "parity", "twin") else mult * rhs
    fixed = dict(fixed)
    assert fixed.keys() <= reduced.keys()
    for key, q in reduced.items():
        high = int(not (isinstance(key, frozenset) and "T" in key
                        and target is not None and target not in key))
        low = fixed.get(key, 0)
        high = fixed.get(key, high)
        total += q * (high if q > 0 else low)
    return total // K
