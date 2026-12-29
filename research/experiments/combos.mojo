"""Every combination of seven stopping rules along the always-origin history
(docs/stopping-rules.md).

From research/:

    mojo run -I mojo experiments/combos.mojo

A walk ends as soon as any rule of a combination ends it. "cut" marks a graph
whose search hit its budget, so a lower bound.
"""

from unfolding.repeats import (
    Adj, Rule, Runs, Trail, NodeBirth, EdgeBirth, EdgeBefore, Column, Depth, advance, BUDGET,
)

comptime ATOMS = 7
comptime COLUMN_ALONE = 1 << 5
comptime MOST_NODES = 3000
"""No graph past this size is searched again."""


struct Combo(Rule):
    """The rules picked by the bits of `mask`."""

    var mask: Int
    var node: Runs
    var edge: Trail
    var node_birth: NodeBirth
    var edge_birth: EdgeBirth
    var edge_before: EdgeBefore
    var column: Column
    var depth: Depth

    def __init__(
        out self, mask: Int, var edge: Trail = Trail(), var node_birth: NodeBirth = NodeBirth(),
        var edge_birth: EdgeBirth = EdgeBirth(), var edge_before: EdgeBefore = EdgeBefore(),
        var column: Column = Column(), var depth: Depth = Depth(),
    ):
        self.mask = mask
        self.node = Runs(1)
        self.edge = edge^
        self.node_birth = node_birth^
        self.edge_birth = edge_birth^
        self.edge_before = edge_before^
        self.column = column^
        self.depth = depth^

    def has(self, atom: Int) -> Bool:
        return self.mask >> atom & 1 == 1

    def enter(mut self, g: Adj, walk: List[Int], w: Int) -> Bool:
        var entered = 0
        while entered < ATOMS:
            var ok = True
            if self.has(entered):
                if entered == 0:
                    ok = self.node.enter(g, walk, w)
                elif entered == 1:
                    ok = self.edge.enter(g, walk, w)
                elif entered == 2:
                    ok = self.node_birth.enter(g, walk, w)
                elif entered == 3:
                    ok = self.edge_birth.enter(g, walk, w)
                elif entered == 4:
                    ok = self.edge_before.enter(g, walk, w)
                elif entered == 5:
                    ok = self.column.enter(g, walk, w)
                else:
                    ok = self.depth.enter(g, walk, w)
            if not ok:
                self._leave(entered)
                return False
            entered += 1
        return True

    def _leave(mut self, entered: Int):
        """Undoes the first `entered` rules."""
        if entered > 0 and self.has(0):
            self.node.leave()
        if entered > 1 and self.has(1):
            self.edge.leave()
        if entered > 2 and self.has(2):
            self.node_birth.leave()
        if entered > 3 and self.has(3):
            self.edge_birth.leave()
        if entered > 4 and self.has(4):
            self.edge_before.leave()
        if entered > 5 and self.has(5):
            self.column.leave()
        if entered > 6 and self.has(6):
            self.depth.leave()

    def leave(mut self):
        self._leave(ATOMS)

    def over(self, g: Adj, h: Adj, vertex: List[Int], depth: List[Int]) -> Self:
        return Self(
            self.mask,
            self.edge.over(g, h, vertex, depth),
            self.node_birth.over(g, h, vertex, depth),
            self.edge_birth.over(g, h, vertex, depth),
            self.edge_before.over(g, h, vertex, depth),
            self.column.over(g, h, vertex, depth),
            self.depth.over(g, h, vertex, depth),
        )

    def name(self) -> String:
        var names: List[String] = ["node", "edge", "node-birth", "edge-birth", "edge-before", "column", "depth"]
        var out = String("")
        for atom in range(ATOMS):
            if self.has(atom):
                out += (" + " if out else "") + names[atom]
        return out


def history[R: Rule](var rule: R) raises -> String:
    """Node counts of G1, G2, ... while they can be searched."""
    var g: Adj = [List[Int]()]
    var out = String("1")
    for _ in range(12):
        var step = advance(g, rule, 0)
        var cut = step.steps >= BUDGET
        out += String(", ", len(g), " cut" if cut else "")
        if cut or len(g) > MOST_NODES:
            break
    return out


def bits(mask: Int) -> Int:
    return 0 if mask == 0 else (mask & 1) + bits(mask >> 1)


def main() raises:
    var sizes = List[String]()
    var smallest = List[String]()
    var count = List[Int]()
    # fewest rules first, so each history is named by a smallest combination
    for many in range(1, ATOMS + 1):
        for mask in range(1, 1 << ATOMS):
            # column alone lets a walk stay for ever, so G2 is infinite
            if bits(mask) != many or mask == COLUMN_ALONE:
                continue
            var rule = Combo(mask)
            var name = rule.name()
            var row = history(rule^)
            var at = -1
            for i in range(len(sizes)):
                if sizes[i] == row:
                    at = i
            if at < 0:
                sizes.append(row)
                smallest.append(name)
                count.append(1)
                print(row, " <- ", name, flush=True)
            else:
                count[at] += 1
    print("\ndistinct histories:", len(sizes))
    for i in range(len(sizes)):
        print(smallest[i], ":", sizes[i], " (", count[i], " combinations)", sep="")
