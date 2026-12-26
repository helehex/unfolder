"""Re-check the headline claims on the histories 0^w, 01^w, (01)^w up to G5."""
from unfolding import *

LONGEST = {"00000": [0, 1, 2, 7, 24], "01111": [0, 1, 3, 7, 17], "01010": [0, 1, 2, 8, 23]}

for letters, expected in LONGEST.items():
    found = []
    for g, r in history(letters):
        D = path_lengths(g, r)
        found.append(max(max(s) for s in D.values() if s))
        U = unfold(g, r, D)
        edges = sum(map(len, U.values())) // 2
        assert edges == sum(len(D[u]) * (len(g[u]) + 1) for u in g)
        assert is_gap_free(D)
        dist = distances(g, r)
        for x in g:
            assert {d for (y, d) in U if y == x} == letter_rule(g, r, D, x), (letters, word(x))
            if letters == "01111" and g is not POINT:
                assert dist[x] == (0 if x == r else word(x)[-1] + 1)
            if letters == "00000" and g is not POINT:
                assert dist[x] == word(x)[-1]
        print(letters, f"nodes {len(g):3d}  edges {sum(map(len, g.values()))//2:3d}  longest {found[-1]}")
    assert found == expected, (letters, found)
print("all checks passed")
