"""Sizes and membership under the repeated directed edge rule, without building graphs
(docs/other-rules/repeat-rules.md, section 3). From research/:

    mojo run -I mojo -I experiments experiments/arc_sizes.mojo

Always-origin history. With a = dist(v) and binom(a, j) the binomial coefficient,

    N_j = sum of binom(a, j) over the vertices,
    M_j = sum of binom(a, j) (deg v + 1),

and N, M of G_{k+1} up to j follow from those of G_k up to j + 1.
"""

from std.math import log2

from memories import closed_form
from unfolding.repeats import distances, edges, Adj


comptime BASE = 1_000_000_000


struct Big(Copyable, Movable, Writable):
    """A natural number with a sign: just enough for the sums below."""

    var limbs: List[Int]
    var negative: Bool

    def __init__(out self, value: Int = 0):
        self.negative = value < 0
        self.limbs = List[Int]()
        var rest = -value if value < 0 else value
        while rest > 0:
            self.limbs.append(rest % BASE)
            rest //= BASE

    def trim(mut self):
        while len(self.limbs) > 0 and self.limbs[len(self.limbs) - 1] == 0:
            _ = self.limbs.pop()
        if len(self.limbs) == 0:
            self.negative = False

    def smaller_size(self, other: Big) -> Bool:
        if len(self.limbs) != len(other.limbs):
            return len(self.limbs) < len(other.limbs)
        for i in range(len(self.limbs) - 1, -1, -1):
            if self.limbs[i] != other.limbs[i]:
                return self.limbs[i] < other.limbs[i]
        return False

    def __add__(self, other: Big) -> Big:
        var out = Big()
        if self.negative == other.negative:
            out.negative = self.negative
            var carry = 0
            for i in range(max(len(self.limbs), len(other.limbs))):
                var s = carry
                if i < len(self.limbs):
                    s += self.limbs[i]
                if i < len(other.limbs):
                    s += other.limbs[i]
                out.limbs.append(s % BASE)
                carry = s // BASE
            if carry > 0:
                out.limbs.append(carry)
        else:
            var flip = self.smaller_size(other)
            ref high = other if flip else self
            ref low = self if flip else other
            out.negative = high.negative
            var borrow = 0
            for i in range(len(high.limbs)):
                var s = high.limbs[i] - borrow
                if i < len(low.limbs):
                    s -= low.limbs[i]
                borrow = 1 if s < 0 else 0
                out.limbs.append(s + BASE if s < 0 else s)
        out.trim()
        return out^

    def __sub__(self, other: Big) -> Big:
        var flipped = other.copy()
        flipped.negative = not other.negative and len(other.limbs) > 0
        return self + flipped

    def __mul__(self, other: Big) -> Big:
        var out = Big()
        if len(self.limbs) == 0 or len(other.limbs) == 0:
            return out^
        out.limbs = List[Int](length=len(self.limbs) + len(other.limbs), fill=0)
        for i in range(len(self.limbs)):
            var carry = 0
            for j in range(len(other.limbs)):
                var s = out.limbs[i + j] + self.limbs[i] * other.limbs[j] + carry
                out.limbs[i + j] = s % BASE
                carry = s // BASE
            out.limbs[i + len(other.limbs)] += carry
        out.negative = self.negative != other.negative
        out.trim()
        return out^

    def divided(self, by: Int) -> Big:
        """Exact division by a small positive number."""
        var out = self.copy()
        var rest = 0
        for i in range(len(self.limbs) - 1, -1, -1):
            var s = rest * BASE + self.limbs[i]
            out.limbs[i] = s // by
            rest = s % by
        out.trim()
        return out^

    def log2(self) -> Float64:
        var n = len(self.limbs)
        var top = 0.0
        for i in range(n - 1, max(n - 3, 0) - 1, -1):
            top = top * Float64(BASE) + Float64(self.limbs[i])
        return log2(top) + Float64(max(n - 3, 0)) * log2(Float64(BASE))

    def digits(self) -> Int:
        if len(self.limbs) == 0:
            return 1
        return 9 * (len(self.limbs) - 1) + String(self.limbs[len(self.limbs) - 1]).byte_length()

    def write_to(self, mut writer: Some[Writer]):
        if len(self.limbs) == 0:
            writer.write("0")
            return
        if self.negative:
            writer.write("-")
        writer.write(self.limbs[len(self.limbs) - 1])
        for i in range(len(self.limbs) - 2, -1, -1):
            var part = String(self.limbs[i])
            for _ in range(9 - part.byte_length()):
                writer.write("0")
            writer.write(part)


def binomials(x: Big, most: Int) -> List[Big]:
    """binom(x, 0 .. most)."""
    var out: List[Big] = [Big(1)]
    for m in range(1, most + 1):
        var next = (out[m - 1] * (x - Big(m - 1))).divided(m)
        out.append(next^)
    return out^


def small_binomials(most: Int) -> List[List[Big]]:
    var rows = List[List[Big]]()
    for n in range(most + 1):
        var row = List[Big]()
        for k in range(n + 1):
            if k == 0 or k == n:
                row.append(Big(1))
            else:
                row.append(rows[n - 1][k - 1] + rows[n - 1][k])
        rows.append(row^)
    return rows^


def reflected(x: List[Big], sums: List[Big], m: Int, pascal: List[List[Big]]) -> Big:
    """The sum over v of weight(v) binom(x - a_v, m), from the weighted sums of
    binom(a, l) in `sums` and binom(x, 0 .. m) in `x`."""
    var total = x[m] * sums[0]
    for l in range(1, m + 1):
        var coefficient = Big()
        for i in range(l, m + 1):
            var term = x[m - i] * pascal[i - 1][l - 1]
            coefficient = coefficient - term if i % 2 == 1 else coefficient + term
        total = total + coefficient * sums[l]
    return total^


@fieldwise_init
struct Level(Copyable, Movable):
    var nodes: Big
    var edges: Big
    var arcs: Big
    """A_k = 2 |E_k| + |G_k|, which is M_0."""


def levels(most: Int) -> List[Level]:
    """G_1 .. G_most."""
    var pascal = small_binomials(most + 1)
    var n = List[Big]()
    var m = List[Big]()
    for j in range(most + 1):
        n.append(Big(1 if j == 0 else 0))
        m.append(Big(1 if j == 0 else 0))
    var out = List[Level]()
    out.append(Level(Big(1), Big(0), Big(1)))
    for k in range(2, most + 1):
        var a = m[0].copy()
        var top = len(n) - 1  # the sums of G_k reach one order less
        var x1 = binomials(a + Big(1), top)
        var x2 = binomials(a + Big(2), top)
        var x3 = binomials(a + Big(3), top)
        var next_n = List[Big]()
        var next_m = List[Big]()
        for j in range(top):
            # lengths a .. A + 2 - a at every vertex, but A + 1 at the root
            var nodes = reflected(x3, n, j + 1, pascal) - n[j + 1] - x2[j]
            # edges of U: from u, to deg u + 1 places, at the lengths a .. A - a
            var ends = reflected(x1, m, j + 1, pascal) + reflected(x2, m, j + 1, pascal)
            ends = ends - m[j + 1] - m[j + 1] - m[j]
            next_m.append(nodes + ends)
            next_n.append(nodes^)
        n = next_n^
        m = next_m^
        out.append(Level(n[0].copy(), (m[0] - n[0]).divided(2), m[0].copy()))
    return out^


def is_node(word: List[Big], known: List[Level]) -> Bool:
    """Is 0 d_2 .. d_k a node of G_k? `known` must hold G_1 .. G_{k-1}."""
    for j in range(1, len(word)):
        var a = word[j - 1].copy()
        var d = word[j].copy()
        var root = len(a.limbs) == 0  # only the root has dist 0
        var low = a.copy()
        var high = known[j - 1].arcs + (Big(1) if root else Big(2) - a)
        if d.smaller_size(low) or high.smaller_size(d):
            return False
    return True


def check_words() raises:
    """The word test against the built graph G4."""
    var known = levels(4)
    var g: Adj = [List[Int]()]
    var words: List[List[Int]] = [[0]]
    for _ in range(3):
        var dist = distances(g, 0)
        var total = 2 * edges(g) + len(g)
        var next = closed_form(g, 0)
        # `closed_form` numbers its nodes by depth, then by vertex.
        var named = List[List[Int]]()
        for d in range(total + 2):
            for w in range(len(g)):
                if dist[w] <= d and d <= (total + 1 if w == 0 else total + 2 - dist[w]):
                    var word = words[w].copy()
                    word.append(d)
                    named.append(word^)
        if len(named) != len(next):
            raise Error("names and nodes differ")
        words = named^
        g = next^
    var accepted = 0
    var tried = 0
    for d2 in range(0, 6):
        for d3 in range(0, 14):
            for d4 in range(0, 112):
                var word: List[Big] = [Big(0), Big(d2), Big(d3), Big(d4)]
                tried += 1
                if is_node(word, known):
                    accepted += 1
    for w in words:
        var word = List[Big]()
        for letter in w:
            word.append(Big(letter))
        if not is_node(word, known):
            raise Error("a node of G4 was refused")
    if accepted != len(g):
        raise Error("the word test accepts " + String(accepted) + " words, G4 has " + String(len(g)))
    print("word test: of", tried, "words it accepts exactly the", accepted, "nodes of G4")


def main() raises:
    check_words()
    var most = 16
    var all = levels(most)
    for k in range(most):
        ref level = all[k]
        if k < 6:
            print("G", k + 1, ": nodes ", level.nodes, ", edges ", level.edges, sep="")
        else:
            var scale = Float64(1 << (k + 1))
            print(
                "G", k + 1, ": nodes have ", level.nodes.digits(), " digits, log2(nodes)/2^k = ",
                level.nodes.log2() / scale, ", log2(2 edges)/2^k = ", (level.edges + level.edges).log2() / scale,
                sep="",
            )
