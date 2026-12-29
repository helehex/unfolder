"""Checks of unfolding/causal.mojo.

Run from research/: mojo run -I mojo mojo/test_causal.mojo
"""

from std.random import seed, random_ui64
from std.testing import assert_equal, assert_true

from unfolding.causal import Causal
from unfolding.open import Configuration
from unfolding.lazy import Walker, walk_within
from unfolding.history import every_walk
from unfolding.pasts import Events, every_past
from unfolding.spacetime import causal_order, TIMELIKE, SPACELIKE, BRANCHLIKE
from unfolding.total import total_unfolding, list_text, birth_node


def label(q: Causal, graph: Int, v: Int) -> String:
    return q.graphs[graph].label(v)


def arrows(q: Causal) -> List[String]:
    """The distinct labelled edges and jumps, without the jump from nothing."""
    var out = List[String]()
    for i in range(1, len(q.events)):
        ref e = q.events[i]
        var from_ = label(q, q.parent[e.graph] if e.jump else e.graph, e.tail)
        var pair = from_ + label(q, e.graph, e.head)
        if pair not in out:
            out.append(pair)
    return out^


def check_total(q: Causal) raises:
    """Every history's events, by label, are the total unfolding's arrows."""
    var levels = total_unfolding(4)
    var mine = arrows(q)
    var theirs = 0
    for k in range(len(levels)):
        ref level = levels[k]
        for e in range(len(level.tail)):
            var a = level.words[level.tail[e]].copy()
            var b = level.words[level.head[e]].copy()
            if a[len(a) - 1] > b[len(b) - 1]:
                swap(a, b)
            assert_true(list_text(a) + list_text(b) in mine)
            theirs += 1
        for e in range(len(level.from_) if k + 1 < len(levels) else 0):
            var a = list_text(level.words[level.from_[e]])
            assert_true(a + list_text(levels[k + 1].words[level.to[e]]) in mine)
            theirs += 1
    assert_equal(len(mine), theirs)
    print("events to G4, by label: the", theirs, "arrows of the total unfolding")


def check_asynchronous(q: Causal) raises:
    """Every cause is at least one tick earlier, the walk's tip exactly one; and
    a step to depth d of G_(k+1) walks no deeper than depth delta + d of G_k."""
    var moves = 0
    for i in range(1, len(q.events)):
        ref e = q.events[i]
        for f in q.tips(i):
            if e.jump:
                assert_equal(q.events[f].time + 1, e.time)
            else:
                assert_equal(q.events[f].time, e.time - 1)
        if e.walked >= 0:
            ref w = q.events[e.walked]
            assert_true(w.time < e.time)
            var p = q.parent[e.graph]
            var delta = q.graphs[p].depth[q.root[e.graph]]
            assert_true(q.graphs[p].depth[w.head] <= delta + q.graphs[e.graph].depth[e.head])
            moves += 1
    print("asynchronous:", len(q.events), "events,", moves, "walked edges, all earlier and no deeper than allowed")


def check_stays(q: Causal) raises:
    """The vertex a stay is on is already needed by the walk that got there."""
    var must = q.before()
    var stays = 0
    for i in range(1, len(q.events)):
        ref e = q.events[i]
        if e.jump or e.walked >= 0:
            continue
        stays += 1
        var p = q.parent[e.graph]
        var vertex = q.graphs[e.graph].column[e.tail]
        for way in e.after:
            var has = False
            for f in way:
                for m in q.made[p][vertex]:
                    has = has or must[f][m]
            assert_true(has)
    print("stays:", stays, "each on a vertex its walk already needs")


def chains(q: Causal, of: List[Int]) raises -> Dict[String, Bool]:
    """The labelled chains of events from event 0, after merging the events that
    `of` numbers alike."""
    var n = 0
    for c in of:
        n = max(n, c + 1)
    var next = List[List[Int]](length=n, fill=List[Int]())
    var names = List[String](length=n, fill=String())
    var following = q.following()
    for i in range(len(q.events)):
        var pair = q.names(i)
        names[of[i]] = pair[0] + pair[1]
        for j in following[i]:
            if of[j] not in next[of[i]]:
                next[of[i]].append(of[j])
    var out = Dict[String, Bool]()
    _chains(next, names, of[0], "", out)
    return out^


def _chains(next: List[List[Int]], names: List[String], i: Int, so_far: String, mut out: Dict[String, Bool]) raises:
    var text = so_far + names[i]
    out[text] = True
    for j in next[i]:
        _chains(next, names, j, text, out)


def check_merge(q: Causal) raises:
    """Merging by class keeps the walks exactly; by label it invents some."""
    var apart = List[Int]()
    var labels = List[Int]()
    var ids = Dict[String, Int]()
    for i in range(len(q.events)):
        apart.append(i)
        var pair = q.names(i)
        var key = pair[0] + pair[1]
        if key not in ids:
            ids[key] = len(ids)
        labels.append(ids[key])
    var real = chains(q, apart)
    var of = q.classes()
    var merged = chains(q, of)
    assert_equal(len(merged), len(real))
    for c in real:
        assert_true(c in merged)
    var loose = chains(q, labels)
    assert_true(len(loose) > len(real))
    var classes = 0
    for c in of:
        classes = max(classes, c + 1)
    print("merged:", classes, "events with the", len(real), "chains of the walks; by label,", len(loose) - len(real), "of", len(loose), "are false")


def check_direction() raises:
    """`names` follows the birth arrows the graphs are built with, each edge
    pointing as the edge it walked: on the always-origin history to G5."""
    var q = Causal()
    var g = 0
    for name in ["0", "00", "000", "0000"]:
        g = q.unfold(g, q.graphs[g].find(name))
    var earlier = 0
    for i in range(1, len(q.events)):
        ref e = q.events[i]
        if e.jump:
            continue
        ref graph = q.graphs[e.graph]
        var born = False
        for k in range(len(graph.tail)):
            born = born or q.names(i)[0] == graph.label(graph.tail[k]) and q.names(i)[1] == graph.label(graph.head[k])
        assert_true(born)
        earlier += Int(e.graph == g and not q.forwards(i))
        if e.walked < 0:
            assert_true(q.forwards(i))  # a stay points to its stay
            continue
        # it starts over the start of the edge walked
        ref w = q.events[e.walked]
        var from_ = e.tail if q.forwards(i) else e.head
        assert_equal(graph.column[from_], w.tail if q.forwards(e.walked) else w.head)
    print("birth direction: as the graphs are built, and as the edge walked;", earlier, "edges of G5 point back in time")
    assert_equal(earlier, 29)


def check_merging_walks() raises:
    """A node two paths reach: either path is enough, and neither is needed."""
    var q = Causal()
    var g = 0
    for name in ["0", "00", "000", "0000"]:
        g = q.unfold(g, q.graphs[g].find(name))
    var several = 0
    for e in q.events:
        several += Int(len(e.after) > 1)
    var must = q.before()
    var may = q.before(False)
    var only_may = 0
    for i in range(len(q.events)):
        for f in range(len(q.events)):
            assert_true(may[i][f] or not must[i][f])
            only_may += Int(may[i][f] and not must[i][f])
    assert_true(several > 0 and only_may > 0)
    var either = 0
    for found in q.smallest():
        either += Int(len(found) > 1)
    assert_true(either > 0)
    check_asynchronous(q)
    check_stays(q)
    print("to G5:", len(q.events), "events,", several, "with a choice of walks,", only_may, "pairs that can but need not be ordered")


def check_birth(q: Causal) raises:
    """The labels of an edge share exactly the birth node at the top of its tree."""
    for i in range(1, len(q.events)):
        ref e = q.events[i]
        if e.jump:
            continue
        ref top = q.events[q.birth(i)]
        var below = q.parent[top.graph]
        var vertex = q.graphs[top.graph].column[top.tail]
        ref g = q.graphs[e.graph]
        var born = birth_node(g.times[e.tail], g.times[e.head])
        assert_equal(list_text(born), list_text(q.graphs[below].times[vertex]))
    print("birth: every edge's shared prefix is the vertex stayed on at the top of its tree")


def check_follow() raises:
    """Every sampled walk of the rule is followed; a path of the merge that
    crosses histories is not."""
    var q = Causal()
    var taken = 0
    for n in range(200):
        seed(n)
        var events = q.follow(walk_within(4))
        taken += len(events)
        # the past cone holds the walk, what it crosses and what made that
        var first = q.past(events)
        for n in range(len(events)):
            assert_true(first[events[n]] > 0 and first[events[n]] <= n + 1)
        for i in range(len(first)):
            ref e = q.events[i]
            if first[i] == 0 or i == 0:
                continue
            if e.walked >= 0:
                assert_true(first[e.walked] > 0 and first[e.walked] <= first[i])
                assert_true(q.events[e.walked].time < e.time)
            # a step of the walk needs the step before it, not the edge's maker
            var tips = q.tips(i)
            if len(tips) == 1 and i not in events:
                assert_true(first[tips[0]] > 0 and first[tips[0]] <= first[i])
    var crossing: List[List[Int]] = [List[Int](), [1], [1, 2], [2, 3], [1, 4], [2, 5]]
    var rejected = False
    try:
        _ = q.follow(crossing)
    except:
        rejected = True
    assert_true(rejected)
    print("follow: 200 walks,", taken, "steps, all walks of one history; the crossing path is rejected")


def check_cone(q: Causal) raises:
    """Every cause is inside the light cone of its effect: neither the steps s
    nor the jumps k go down (docs/rule/causal.md, section 1). A link of the walk is
    on the cone."""
    for i in range(1, len(q.events)):
        ref e = q.events[i]
        var causes = q.tips(i)
        for f in causes:
            var k = e.level - q.events[f].level
            var s = e.time - q.events[f].time - k
            assert_true((s == 1 and k == 0) or (s == 0 and k == 1))
        if e.walked >= 0:
            var k = e.level - q.events[e.walked].level
            assert_equal(k, 1)
            assert_true(e.time - q.events[e.walked].time - k >= 0)
    print("light cone: every cause inside it,", len(q.events), "events")


def check_pasts(levels: Int) raises:
    """The pasts read off labels (pasts.mojo) are the smallest enablings: as many
    of them, with as many steps and jumps each."""
    var q = Causal()
    var taken = List[List[Int]]()
    for w in every_walk(levels):
        taken.append(q.follow(w))
    var makings = q.makings()
    var built = Dict[String, Bool]()
    for t in taken:
        var sets = q.enabling(t, makings)
        var names = List[String]()
        for e in sets[0]:
            names.append(event_name(q, e))
        sort(names)
        built[String("|").join(names)] = True
    # no walk to G_levels is longer than this
    var events = Events()
    var read = every_past(events, 100, levels)
    var keys = List[String](length=len(events.jump), fill=String(""))
    for entry in events.ids.items():
        keys[entry.value] = entry.key
    for past in read:
        var names = List[String]()
        for e in past:
            names.append(keys[e])
        sort(names)
        if len(past) > 1:  # not the start, [], which is not followed
            assert_true(String("|").join(names) in built, "a past no walk has")
    # the start, [], is read as a walk too
    assert_equal(len(read), len(built) + 1)
    print("pasts from labels: all", len(read), String("of the walks to G", levels))


def check_chains(levels: Int) raises:
    """With an event a past, the longest chain between two related events is at
    most their difference in time, and sometimes less."""
    var events = Events()
    var pasts = every_past(events, 100, levels)
    var t = List[Int]()
    var has = List[List[Bool]]()
    for past in pasts:
        t.append(events.time(events.top(past)))
        var row = List[Bool](length=len(events.jump), fill=False)
        for e in past:
            row[e] = True
        has.append(row^)

    def within_(a: Int, b: Int) {imm pasts, imm has} -> Bool:
        for e in pasts[a]:
            if not has[b][e]:
                return False
        return True

    var related = 0
    var short = 0
    for i in range(1, len(pasts)):
        # the events before event i, itself last, earliest first
        var under = List[Int]()
        var last = t[i]
        for time_ in range(last + 1):
            for j in range(len(pasts)):
                if t[j] == time_ and within_(j, i):
                    under.append(j)
        for a in range(len(under) - 1):
            var far = List[Int](length=len(under), fill=-1)
            far[a] = 0
            for b in range(a + 1, len(under)):
                for c in range(a, b):
                    if far[c] >= 0 and within_(under[c], under[b]):
                        far[b] = max(far[b], far[c] + 1)
            var gap = last - t[under[a]]
            assert_true(far[len(under) - 1] <= gap)
            if under[a]:  # not from the start
                related += 1
                short += Int(far[len(under) - 1] < gap)
            else:
                assert_equal(far[len(under) - 1], gap)
    if levels == 4:
        assert_equal(related + len(pasts) - 1, 1175)
        assert_equal(short, 69)
    print("chains:", short, "of", related, "related pairs closer than their difference in time")


def check_interval(depth: Int) raises:
    """The sum a + b is a metric on all events: zero only on the same one, and no detour
    is shorter. a is 0 exactly on the causal order, and t from the start."""
    var order = causal_order(depth)
    var n = len(order.t)
    var a = List[List[Int]](length=n, fill=List[Int](length=n, fill=0))
    for p in range(n):
        for q in range(n):
            a[p][q] = order.apart(p, q)
    var kinds: List[Int] = [0, 0, 0]
    for p in range(n):
        assert_equal(a[p][0], order.t[p])
        for q in range(n):
            assert_equal(a[p][q] == 0, order.under[q][p])
            assert_equal(a[p][q] + a[q][p] == 0, p == q)
            if q < p:
                kinds[order.kind(p, q)] += 1
            for r in range(n):
                assert_true(a[p][r] <= a[p][q] + a[q][r])
    print(
        "interval: a metric on", n, "events; pairs timelike", kinds[TIMELIKE],
        ", spacelike", kinds[SPACELIKE], ", branchlike", kinds[BRANCHLIKE],
    )


def check_jump_cost() raises:
    """With a jump costing c ticks (docs/rule/causal.md, "What a jump costs"), the
    shortest path between two nodes of the merge, in any direction, is the one
    at c = 0 plus c for each level between them. To G5."""
    var levels = total_unfolding(5)
    var level = List[Int]()
    var base = List[Int]()
    for k in range(len(levels)):
        base.append(len(level))
        for _ in range(levels[k].size()):
            level.append(k)
    var n = len(level)
    var near = List[List[Int]](length=n, fill=List[Int]())
    var jump = List[List[Bool]](length=n, fill=List[Bool]())

    def join(a: Int, b: Int, is_jump: Bool) {mut near, mut jump}:
        near[a].append(b)
        jump[a].append(is_jump)
        near[b].append(a)
        jump[b].append(is_jump)

    for k in range(len(levels)):
        ref l = levels[k]
        for e in range(len(l.tail)):
            join(base[k] + l.tail[e], base[k] + l.head[e], False)
        for e in range(len(l.from_) if k + 1 < len(levels) else 0):
            join(base[k] + l.from_[e], base[k + 1] + l.to[e], True)

    def shortest(p: Int, cost: Int) {imm near, imm jump} -> List[Int]:
        var d = List[Int](length=len(near), fill=1000000)
        d[p] = 0
        var queue: List[Int] = [p]
        var at = 0
        while at < len(queue):
            var a = queue[at]
            at += 1
            for i in range(len(near[a])):
                var b = near[a][i]
                var c = d[a] + (cost if jump[a][i] else 1)
                if c < d[b]:
                    d[b] = c
                    queue.append(b)
        return d^

    for p in range(n):
        var free = shortest(p, 0)
        for cost in [1, 5]:
            var d = shortest(p, cost)
            for q in range(n):
                assert_equal(d[q], free[q] + cost * abs(level[p] - level[q]))
    print("jump cost: shortest paths between the", n, "nodes to G5 shift by cost * level gap")


def event_name(q: Causal, e: Int) raises -> String:
    """Event e as pasts.mojo names it: the roots jumped to, and for a step the
    edge's two labels, earlier first."""
    if e == 0:
        return String("")
    ref event = q.events[e]
    var roots = String("")
    var g = event.graph
    while g > 0:
        for f in q.made[g][q.graphs[g].node(root_label(q, g))]:
            if q.events[f].jump:
                var here = list_text(q.graphs[g].times[q.events[f].head])
                here += roots
                roots = here^
        g = q.parent[g]
    if event.jump:
        return roots
    ref h = q.graphs[event.graph]
    return roots + ":" + list_text(h.times[event.tail]) + list_text(h.times[event.head])


def root_label(q: Causal, g: Int) -> List[Int]:
    """The label of the node graph g starts at."""
    ref h = q.graphs[g]
    for v in range(h.size()):
        if h.depth[v] == 0:
            return h.times[v].copy()
    return List[Int]()


def first_of(q: Causal, made: Int, among: List[Int], mut known: Dict[Int, List[Float64]]) raises -> List[Float64]:
    """Picking evenly among the open events, with `made` a bit for each event
    made: the chance that each of `among` is the first of them to be made."""
    if made in known:
        return known[made].copy()
    var flags = List[Bool]()
    for i in range(len(q.events)):
        flags.append(Bool((made >> i) & 1))
    var open = q.enabled(flags)
    var out = List[Float64](length=len(among), fill=0.0)
    for i in open:
        var share = 1.0 / Float64(len(open))
        if i in among:
            for k in range(len(among)):
                if among[k] == i:
                    out[k] += share
        else:
            var next = first_of(q, made | (1 << i), among, known)
            for k in range(len(among)):
                out[k] += share * next[k]
    known[made] = out.copy()
    return out^


def check_growth() raises:
    """One event at a time, against one walker (docs/rule/causal.md, "One event
    at a time"), on the events of G2, both G3 and the G4 started at [1,2]."""
    var q = Causal()
    var g2 = q.unfold(0, 0)
    var g3 = q.unfold(g2, q.graphs[g2].find("[1]"))
    _ = q.unfold(g2, q.graphs[g2].find("[2]"))
    _ = q.unfold(g3, q.graphs[g3].find("[1,2]"))
    assert_true(len(q.events) < 63)  # one bit each
    var at = Dict[String, Int]()
    for i in range(len(q.events)):
        var pair = q.names(i)
        at[(pair[0] + pair[1]).replace(" ", "")] = i

    def open_names(made: List[String]) raises {imm} -> List[String]:
        var flags = List[Bool](length=len(q.events), fill=False)
        flags[0] = True  # [], the vertex of G1
        for name in made:
            flags[at[name]] = True
        var out = List[String]()
        for i in q.enabled(flags):
            var pair = q.names(i)
            out.append((pair[0] + pair[1]).replace(" ", ""))
        sort(out)
        return out^

    var start: List[String] = ["[][1]"]
    assert_equal(String(", ").join(open_names(start)), "[1][1,2], [1][2]")
    start.append("[1][1,2]")
    assert_equal(String(", ").join(open_names(start)), "[1,2][1,2,3], [1,2][1,3], [1][2]")
    var among: List[Int] = [at["[1,2][1,3]"], at["[1,2][1,2,3]"], at["[1,2][2,3]"]]
    var known = Dict[Int, List[Float64]]()
    var made = 1 | (1 << at["[][1]"]) | (1 << at["[1][1,2]"])
    var chance = first_of(q, made, among, known)
    assert_true(abs(chance[0] - 4.0 / 9.0) < 1e-12)
    assert_true(abs(chance[1] - 4.0 / 9.0) < 1e-12)
    assert_true(abs(chance[2] - 1.0 / 9.0) < 1e-12)

    # a walker at [1,2] has all of G2, so it is offered all three
    var w = Walker()
    w.take(w.moves(), 0)
    var moves = w.moves()
    w.take(moves, len(moves))
    assert_equal(len(w.moves()) + 1, 3)
    print("one event at a time: the first move out of [1,2] is 4/9, 4/9, 1/9; a walker's is 1/3 each")


def check_configurations(levels: Int, runs: Int, steps: Int) raises:
    """A Configuration, which builds only what is made, offers the events that
    the built graphs say are open, on random runs that stay within G_levels."""
    var q = Causal()
    q.every(levels)
    var at = Dict[String, Int]()
    var history = List[String]()
    for g in range(len(q.graphs)):
        var p = q.parent[g]
        history.append(String() if p < 0 else history[p] + label(q, p, q.root[g]).replace(" ", "") + ";")
    var names = List[String]()
    for i in range(len(q.events)):
        ref e = q.events[i]
        var from_ = "" if i == 0 else label(q, q.parent[e.graph] if e.jump else e.graph, e.tail)
        names.append(history[e.graph] + " " + (from_ + label(q, e.graph, e.head)).replace(" ", ""))
        at[names[i]] = i
    assert_equal(len(at), len(q.events))

    seed(1)
    var compared = 0
    for _ in range(runs):
        var c = Configuration(levels)
        var made = List[Bool](length=len(q.events), fill=False)
        made[0] = True
        for _ in range(steps):
            var open = c.open()
            var theirs = q.enabled(made)
            assert_equal(len(open), len(theirs))
            if not open:
                break
            var offered = List[Bool](length=len(q.events), fill=False)
            for pick in open:
                var next = c.copy()
                var i = at[next.name(next.make(pick))]
                assert_true(not offered[i])
                offered[i] = True
            for i in theirs:
                assert_true(offered[i])
            compared += 1
            var e = c.make(open[Int(random_ui64(0, UInt64(len(open) - 1)))])
            made[at[c.name(e)]] = True
    print("configurations to G" + String(levels) + ":", compared, "open sets as the built graphs give them")


def main() raises:
    check_configurations(3, 100, 30)
    check_configurations(4, 100, 60)
    check_growth()
    var q = Causal()
    q.every(4)
    assert_equal(len(q.graphs), 14)
    check_total(q)
    check_asynchronous(q)
    check_stays(q)
    check_merge(q)
    check_birth(q)
    check_cone(q)
    check_pasts(5)
    check_chains(4)
    check_interval(6)
    check_jump_cost()
    check_merging_walks()
    check_direction()
    check_follow()
