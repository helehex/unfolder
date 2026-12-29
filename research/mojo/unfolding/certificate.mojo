"""Upper-bound certificates for longest paths, and their checker.

It needs no solver: the saved certificates are in lengths/ (docs/paths/path-lengths.md
says how they were found).
A certificate lists valid linear inequalities with integer multipliers. Each
inequality is rebuilt here from its description, so only the multipliers and the
choice of sets come from outside, and any choice gives a true bound.

Variables: x[e] for the edges of the block and for one edge (v, T) per node
v != root, and y[v]. A path from the root ending at a node t satisfies

    node v         x(delta(v)) - 2 y[v]  = 0          v not the root, not T
    end t          x(delta(t))           = 1          t the root or T
    connect w S    x(delta(S)) - 2 y[w] >= 0          w in S; root, T outside S
    twin a b       y[a] - y[b] >= 0                   a, b with the same neighbours,
                        neither root nor target: swap them in any path that breaks it
    parity S F     x(delta(S) - F) - x(F) >= 1 - |F| - [the closing edge
                        T-root crosses S and is not in F],  |F| + [it is in F] odd

where parity counts the path closed into a cycle by an edge T-root. Every x and y
lies in [0, 1], and x[(v, T)] = 0 unless v is an allowed end.

Nodes are numbers 0 .. n - 1, and `T` and `CLOSING` are negative.
"""

comptime T = -1
"""The extra node that every possible end is joined to."""
comptime CLOSING = -2
"""Both ends of the closing edge T - root, as a member of F."""

comptime NODE = 0
comptime END = 1
comptime CONNECT = 2
comptime TWIN = 3
comptime PARITY = 4


@fieldwise_init
struct Row(Copyable, Movable):
    """One inequality and its multiplier. `a` is the node of node, end and
    connect, or the first twin, and `b` the second twin."""

    var kind: Int
    var a: Int
    var b: Int
    var set: List[Int]
    var chosen: List[Tuple[Int, Int]]
    var mult: Int


@fieldwise_init
struct Case(Copyable, Movable):
    """One node of a tree of case splits. A leaf has `zero` < 0. Otherwise the
    variable x[(u, v)], or y[u] when v == T - 2, is 0 in `zero` and 1 in `one`."""

    var u: Int
    var v: Int
    var zero: Int
    var one: Int
    var rows: List[Row]


comptime Y = -3
"""As the second end of a variable: it is y[u]."""


def require(condition: Bool, what: String) raises:
    if not condition:
        raise Error("bad certificate: " + what)


struct Checker(Movable):
    var edges: List[Tuple[Int, Int]]
    """The block's edges, then (v, T) for every block node v != root."""
    var incident: List[List[Int]]
    """Variables at each node; T's list is last."""
    var y: List[Int]
    """The variable y[v] of each node, or -1."""
    var lookup: Dict[Int, Int]
    var n: Int
    var root: Int
    var in_block: Int

    def __init__(out self, n: Int, block: List[Tuple[Int, Int]], root: Int) raises:
        self.n = n
        self.root = root
        self.edges = block.copy()
        self.in_block = len(block)
        var nodes = List[Bool](length=n, fill=False)
        for e in block:
            require(e[0] >= 0 and e[1] >= 0, "edge to T inside the block")
            nodes[e[0]] = True
            nodes[e[1]] = True
        require(nodes[root], "the root is outside the block")
        for v in range(n):
            if nodes[v] and v != root:
                self.edges.append((v, T))
        self.incident = List[List[Int]](length=n + 1, fill=List[Int]())
        self.lookup = Dict[Int, Int]()
        self.y = List[Int](length=n, fill=-1)
        for i in range(len(self.edges)):
            var e = self.edges[i]
            require(e[0] != e[1], "a loop")
            var key = self.key(e[0], e[1])
            require(key not in self.lookup, "a repeated edge")
            self.lookup[key] = i
            self.incident[self.slot(e[0])].append(i)
            self.incident[self.slot(e[1])].append(i)
        var next = len(self.edges)
        for v in range(n):
            if nodes[v] and v != root:
                self.y[v] = next
                next += 1

    def slot(self, v: Int) -> Int:
        return self.n if v == T else v

    def key(self, a: Int, b: Int) -> Int:
        var i = self.slot(a)
        var j = self.slot(b)
        return min(i, j) * (self.n + 1) + max(i, j)

    def variable(self, u: Int, v: Int) raises -> Int:
        if v == Y:
            require(self.y[u] >= 0, "no such y")
            return self.y[u]
        var key = self.key(u, v)
        require(key in self.lookup, "no such edge")
        return self.lookup[key]

    def has_node(self, v: Int) -> Bool:
        return v >= 0 and v < self.n and len(self.incident[v]) > 0

    def check(self, target: Int, K: Int, rows: List[Row], fixed: Dict[Int, Int]) raises -> Int:
        """The bound proved for the longest path from the root to `target` (T: to
        anywhere), when the variables in `fixed` have the given values."""
        require(target == T or self.has_node(target), "the target is outside the block")
        var m = len(self.edges)
        var size = m
        for v in range(self.n):
            size += 1 if self.y[v] >= 0 else 0
        # K times the objective, the number of block edges used.
        var reduced = List[Int](length=size, fill=0)
        for i in range(self.in_block):
            reduced[i] = K
        var total = 0
        var inside = List[Bool](length=self.n + 1, fill=False)
        for row in rows:
            var mult = row.mult
            require(abs(mult) < 1 << 40, "a multiplier too large for 64 bits")
            var keys = List[Int]()
            var coeffs = List[Int]()
            var rhs = 0
            if row.kind == NODE:
                var v = row.a
                require(v != self.root and self.has_node(v), "node row")
                for i in self.incident[v]:
                    keys.append(i)
                    coeffs.append(1)
                keys.append(self.y[v])
                coeffs.append(-2)
            elif row.kind == END:
                require(row.a == self.root or row.a == T, "end row")
                for i in self.incident[self.slot(row.a)]:
                    keys.append(i)
                    coeffs.append(1)
                rhs = 1
            elif row.kind == TWIN:
                var a = row.a
                var b = row.b
                require(mult >= 0 and a != b and self.has_node(a) and self.has_node(b), "twin row")
                require(self.same_neighbours(a, b), "not twins")
                require(
                    a != self.root and b != self.root and a != target and b != target and target != T,
                    "a twin that is the root or the target",
                )
                keys = [self.y[a], self.y[b]]
                coeffs = [1, -1]
            else:
                require(mult >= 0 and (row.kind == CONNECT or row.kind == PARITY), "cut row")
                for v in row.set:
                    require(v == T or self.has_node(v), "a set leaving the block")
                    inside[self.slot(v)] = True
                var cut = List[Int]()
                for v in row.set:
                    for i in self.incident[self.slot(v)]:
                        var e = self.edges[i]
                        if inside[self.slot(e[0])] != inside[self.slot(e[1])]:
                            cut.append(i)
                # A node listed twice must not count its edges twice.
                sort(cut)
                var unique = List[Int]()
                for i in cut:
                    if not unique or unique[len(unique) - 1] != i:
                        unique.append(i)
                if row.kind == CONNECT:
                    var w = row.a
                    require(
                        self.has_node(w) and inside[w] and not inside[self.root] and not inside[self.n],
                        "connect row",
                    )
                    for i in unique:
                        keys.append(i)
                        coeffs.append(1)
                    keys.append(self.y[w])
                    coeffs.append(-2)
                else:
                    var closing = False
                    var chosen = Dict[Int, Bool]()
                    for e in row.chosen:
                        if e[0] == CLOSING:
                            closing = True
                        else:
                            chosen[self.variable(e[0], e[1])] = True
                    var crosses = inside[self.root] != inside[self.n]
                    var in_cut = 0
                    for i in unique:
                        keys.append(i)
                        if i in chosen:
                            coeffs.append(-1)
                            in_cut += 1
                        else:
                            coeffs.append(1)
                    require(in_cut == len(chosen), "F is not inside the cut")
                    require(crosses or not closing, "the closing edge does not cross")
                    require((len(chosen) + Int(closing)) % 2 == 1, "F is even")
                    rhs = 1 - len(chosen) - Int(crosses and not closing)
                for v in row.set:
                    inside[self.slot(v)] = False
            # max c.x <= c.x + lam (C x - d)  for a cut,  + pi (b - A x)  otherwise
            var cut_kind = row.kind >= CONNECT
            for k in range(len(keys)):
                reduced[keys[k]] += mult * coeffs[k] if cut_kind else -mult * coeffs[k]
            total += -mult * rhs if cut_kind else mult * rhs
        for i in range(size):
            var q = reduced[i]
            var high = 1
            if i >= self.in_block and i < m and target != T and self.edges[i][0] != target:
                high = 0
            var low = 0
            if i in fixed:
                low = fixed[i]
                high = fixed[i]
            total += q * (high if q > 0 else low)
        return total // K

    def same_neighbours(self, a: Int, b: Int) -> Bool:
        var near = List[List[Int]]()
        for v in [a, b]:
            var list = List[Int]()
            for i in self.incident[v]:
                var e = self.edges[i]
                if e[0] != T and e[1] != T:
                    list.append(e[1] if e[0] == v else e[0])
            sort(list)
            near.append(list^)
        if len(near[0]) != len(near[1]):
            return False
        for k in range(len(near[0])):
            if near[0][k] != near[1][k]:
                return False
        return True

    def check_tree(self, target: Int, K: Int, cases: List[Case], at: Int, mut fixed: Dict[Int, Int]) raises -> Int:
        """A certificate with case splits. Every variable of a path is 0 or 1, so
        the larger bound of the two cases covers all paths."""
        ref case_ = cases[at]
        if case_.zero < 0:
            return self.check(target, K, case_.rows, fixed)
        var key = self.variable(case_.u, case_.v)
        require(key not in fixed, "a variable split twice")
        fixed[key] = 0
        var zero = self.check_tree(target, K, cases, case_.zero, fixed)
        fixed[key] = 1
        var one = self.check_tree(target, K, cases, case_.one, fixed)
        _ = fixed.pop(key)
        return max(zero, one)


@fieldwise_init
struct Certificate(Movable):
    """A certificate without case splits, as saved in a file. Nodes are written
    by name, one row per line."""

    var K: Int
    var root: Int
    var bound: Int
    var edges: List[Tuple[Int, Int]]
    var rows: List[Row]


def read(path: String) raises -> String:
    with open(path, "r") as f:
        return f.read()


def _node(word: String, ids: Dict[String, Int]) raises -> Int:
    return T if word == "T" else ids[word]


def parse_row(parts: List[String], ids: Dict[String, Int]) raises -> Row:
    var head = parts[0]
    var row = Row(NODE, T, T, List[Int](), List[Tuple[Int, Int]](), atol(parts[1]))
    if head == "node" or head == "end":
        row.kind = NODE if head == "node" else END
        row.a = _node(parts[2], ids)
    elif head == "connect":
        row.kind = CONNECT
        row.a = _node(parts[2], ids)
        for i in range(3, len(parts)):
            row.set.append(_node(parts[i], ids))
    elif head == "twin":
        row.kind = TWIN
        row.a = _node(parts[2], ids)
        row.b = _node(parts[3], ids)
    else:
        require(head == "parity", "unknown row " + head)
        row.kind = PARITY
        var after = False
        for i in range(2, len(parts)):
            if parts[i] == "|":
                after = True
            elif not after:
                row.set.append(_node(parts[i], ids))
            elif parts[i] == "closing":
                row.chosen.append((CLOSING, CLOSING))
            else:
                var ends = parts[i].split(":")
                row.chosen.append((_node(String(ends[0]), ids), _node(String(ends[1]), ids)))
    return row^


def fields(line: String) -> List[String]:
    var parts = List[String]()
    for p in line.split(" "):
        if p:
            parts.append(String(p))
    return parts^


def load_certificate(path: String, ids: Dict[String, Int]) raises -> Certificate:
    var K = 0
    var root = -1
    var bound = -1
    var edges = List[Tuple[Int, Int]]()
    var rows = List[Row]()
    for line in read(path).split("\n"):
        var parts = fields(String(line))
        if not parts:
            continue
        var head = parts[0]
        if head == "K":
            K = atol(parts[1])
        elif head == "root":
            root = _node(parts[1], ids)
        elif head == "bound":
            bound = atol(parts[1])
        elif head == "edge":
            edges.append((_node(parts[1], ids), _node(parts[2], ids)))
        else:
            rows.append(parse_row(parts, ids))
    return Certificate(K, root, bound, edges^, rows^)


@fieldwise_init
struct Proof(Copyable, Movable):
    """A tree of case splits and the end nodes it is applied to."""

    var cases: List[Case]
    var top: Int
    var targets: List[Int]


def _tree(lines: List[List[String]], mut at: Int, ids: Dict[String, Int], mut cases: List[Case]) raises -> Int:
    require(at < len(lines), "a tree cut short")
    var head = lines[at][0]
    if head == "split":
        var u = _node(lines[at][1], ids)
        var v = Y if lines[at][2] == "y" else _node(lines[at][2], ids)
        at += 1
        var zero = _tree(lines, at, ids, cases)
        var one = _tree(lines, at, ids, cases)
        cases.append(Case(u, v, zero, one, List[Row]()))
    else:
        require(head == "leaf", "expected a leaf or a split")
        at += 1
        var rows = List[Row]()
        while at < len(lines) and lines[at][0] != "leaf" and lines[at][0] != "split" and lines[at][0] != "for":
            rows.append(parse_row(lines[at], ids))
            at += 1
        cases.append(Case(T, T, -1, -1, rows^))
    return len(cases) - 1


def load_proofs(path: String, ids: Dict[String, Int]) raises -> List[Proof]:
    """A file of trees, each followed by `for` and the end nodes. K is that of
    the global certificate."""
    var lines = List[List[String]]()
    for line in read(path).split("\n"):
        var parts = fields(String(line))
        if parts and not parts[0].startswith("#"):
            lines.append(parts^)
    var out = List[Proof]()
    var at = 0
    while at < len(lines):
        var cases = List[Case]()
        var top = _tree(lines, at, ids, cases)
        require(at < len(lines) and lines[at][0] == "for", "a tree without its nodes")
        var targets = List[Int]()
        for i in range(1, len(lines[at])):
            targets.append(_node(lines[at][i], ids))
        at += 1
        out.append(Proof(cases^, top, targets^))
    return out^
