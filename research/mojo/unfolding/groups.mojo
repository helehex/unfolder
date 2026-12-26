"""Permutation groups from generators: randomised Schreier-Sims.

The order returned is always a lower bound. When it equals a known upper bound,
such as the order of the full automorphism group, it is exact.
"""

from std.random import random_ui64, seed

from .symmetry import Order


def _compose(a: List[Int], b: List[Int]) -> List[Int]:
    """First a, then b."""
    var out = List[Int](capacity=len(a))
    for x in a:
        out.append(b[x])
    return out^


def _inverse(a: List[Int]) -> List[Int]:
    var out = List[Int](length=len(a), fill=0)
    for i in range(len(a)):
        out[a[i]] = i
    return out^


@fieldwise_init
struct _Level(Copyable, Movable):
    var base: Int
    var gens: List[List[Int]]
    var reps: Dict[Int, List[Int]]
    """For each orbit point x, a permutation taking base to x."""


def _moved(p: List[Int]) -> Int:
    for i in range(len(p)):
        if p[i] != i:
            return i
    return -1


def _grow(mut level: _Level) raises:
    var queue = List[Int]()
    for e in level.reps.items():
        queue.append(e.key)
    var i = 0
    while i < len(queue):
        var x = queue[i]
        for g in level.gens:
            var y = g[x]
            if y not in level.reps:
                level.reps[y] = _compose(level.reps[x], g)
                queue.append(y)
        i += 1


def _sift(mut chain: List[_Level], var p: List[Int]) raises -> Bool:
    """Add p to the group. False if it was already there."""
    var depth = 0
    while True:
        var m = _moved(p)
        if m < 0:
            return False
        if depth == len(chain):
            var reps = Dict[Int, List[Int]]()
            var identity = List[Int]()
            for i in range(len(p)):
                identity.append(i)
            reps[m] = identity^
            chain.append(_Level(m, List[List[Int]](), reps^))
        var image = p[chain[depth].base]
        if image not in chain[depth].reps:
            # p fixes all earlier base points, so it belongs to every level
            # down to this one.
            for i in range(depth + 1):
                chain[i].gens.append(p.copy())
                _grow(chain[i])
            return True
        p = _compose(p, _inverse(chain[depth].reps[image]))
        depth += 1


def generated_order(gens: List[List[Int]]) raises -> Order:
    var order = Order()
    var pool = List[List[Int]]()
    for g in gens:
        if _moved(g) >= 0:
            pool.append(g.copy())
    if len(pool) == 0:
        return order^
    seed(1)
    var chain = List[_Level]()
    for g in pool:
        _ = _sift(chain, g.copy())
    # Product replacement: keep multiplying pool members to get random elements.
    # The pool is first padded to ten by repeating the generators.
    var distinct = len(pool)
    while len(pool) < 10:
        var extra = pool[len(pool) % distinct].copy()
        pool.append(extra^)
    var acc = pool[0].copy()
    var quiet = 0
    while quiet < 60:
        var i = Int(random_ui64(0, UInt64(len(pool) - 1)))
        var j = Int(random_ui64(0, UInt64(len(pool) - 1)))
        if i == j:
            continue
        pool[i] = _compose(pool[i], pool[j])
        acc = _compose(acc, pool[i])
        if _sift(chain, acc.copy()):
            quiet = 0
        else:
            quiet += 1
    for level in chain:
        order.times(len(level.reps))
    return order^
