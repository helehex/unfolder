"""The levels of the columns of G6 of 0^w (docs/paths/window.md, "Column levels").

A node of G6 is (u, d), u a node of G5. Its own-parity depths are d in D(u); the level of
the column is the value of the longest path l(u, d) taken most often over them.
"""


struct Table(Movable):
    """The saved bounds on the longest path to every node of G6, by depth word."""

    var lower: Dict[String, Int]
    var upper: Dict[String, Int]

    def __init__(out self, name: String) raises:
        var lower = Dict[String, Int]()
        var upper = Dict[String, Int]()
        with open(name, "r") as f:
            for line in f.read().split("\n"):
                if line and not line.startswith("#"):
                    var p = line.split(" ")
                    lower[String(p[0])] = atol(p[1])
                    upper[String(p[0])] = atol(p[2])
        self.lower = lower^
        self.upper = upper^


def own_depths(row: List[Bool]) -> List[Int]:
    """D(u) as a list, from one row of `path_lengths`."""
    var out = List[Int]()
    for d in range(len(row)):
        if row[d]:
            out.append(d)
    return out^


def column_level(table: Table, word: String, depths: List[Int]) raises -> Int:
    """The most frequent lower bound over (word, d), d in `depths`."""
    var count = Dict[Int, Int]()
    var most = 0
    var level = -1
    for d in depths:
        var l = table.lower[word + "." + String(d)]
        count[l] = count.get(l, 0) + 1
        if count[l] > most:
            most = count[l]
            level = l
    return level
