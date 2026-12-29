"""The lattice every graph of every rule sits in (docs/lattice.md).

A node of G_(k+1) is its word of k depths, a point of N^k. Two nodes are joined
only if their difference is 0 on a prefix and +1 or -1 on all the rest, so a
rule, and a history, only choose which of these edges are there. The shared
prefix is the edge's birth node (total.mojo, `birth_node`).
"""


def is_step(a: List[Int], b: List[Int]) -> Bool:
    """a and b are neighbours in the lattice."""
    var moved = False
    for i in range(len(a)):
        var change = b[i] - a[i]
        if change == 1 or change == -1:
            moved = True
        elif change or moved:
            return False
    return moved


def distance(a: List[Int], b: List[Int]) -> Int:
    """The fewest lattice steps from a to b. Entry i moves in n_i of the steps,
    so n_i >= |b_i - a_i| with the same parity, and n never decreases with i."""
    var n = 0
    for i in range(len(a)):
        var change = abs(b[i] - a[i])
        n = max(n, change)
        n += (n - change) & 1
    return n
