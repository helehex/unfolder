"""Edge labels on transparent drawings: break the edge where it is clearest."""

from std.math import sqrt

from figures.scene import Scene


def _to_segment(px: Float64, py: Float64, ax: Float64, ay: Float64, bx: Float64, by: Float64) -> Float64:
    var dx = bx - ax
    var dy = by - ay
    var n2 = dx * dx + dy * dy
    var t = 0.0
    if n2 > 0:
        t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / n2))
    var ex = ax + t * dx - px
    var ey = ay + t * dy - py
    return sqrt(ex * ex + ey * ey)


struct Labeller(Movable):
    """Knows every edge of one graph, and the labels already placed."""

    var x1: List[Float64]
    var y1: List[Float64]
    var x2: List[Float64]
    var y2: List[Float64]
    var px: List[Float64]
    var py: List[Float64]

    def __init__(out self):
        self.x1 = List[Float64]()
        self.y1 = List[Float64]()
        self.x2 = List[Float64]()
        self.y2 = List[Float64]()
        self.px = List[Float64]()
        self.py = List[Float64]()

    def add(mut self, x1: Float64, y1: Float64, x2: Float64, y2: Float64):
        self.x1.append(x1)
        self.y1.append(y1)
        self.x2.append(x2)
        self.y2.append(y2)

    def draw(
        mut self,
        mut s: Scene,
        e: Int,
        label: String,
        r: Float64,
        color: String,
        width: Float64,
        arrow: Float64,
        size: Int = 13,
        dash: String = "",
    ):
        """Draws the e-th edge added, broken around its label."""
        var ax = self.x1[e]
        var ay = self.y1[e]
        var bx = self.x2[e]
        var by = self.y2[e]
        var n = sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay))
        var ux = (bx - ax) / n
        var uy = (by - ay) / n
        var scale = Float64(size) / 13
        var half = 3.8 * scale * Float64(label.count_codepoints()) + 2

        var best = 0.5
        var clear = -1.0
        for t in [0.5, 0.4, 0.6, 0.33, 0.67, 0.27, 0.73]:
            var x = ax + t * (bx - ax)
            var y = ay + t * (by - ay)
            var room = min(min(t, 1.0 - t) * n - r - 6, 30.0)
            for other in range(len(self.x1)):
                if other != e:
                    room = min(room, _to_segment(x, y, self.x1[other], self.y1[other], self.x2[other], self.y2[other]))
            for i in range(len(self.px)):
                var ex = x - self.px[i]
                var ey = y - self.py[i]
                room = min(room, sqrt(ex * ex + ey * ey) - half)
            # Nearer the middle wins unless another place is clearly better.
            if room > clear + 3:
                best = t
                clear = room
        var mx = ax + best * (bx - ax)
        var my = ay + best * (by - ay)
        self.px.append(mx)
        self.py.append(my)

        # The break is as long as the label is in the direction of the edge.
        var gap = min(half / max(abs(ux), 0.001), 9.0 * scale / max(abs(uy), 0.001))
        s.line(ax + ux * r, ay + uy * r, mx - ux * gap, my - uy * gap, color, width, dash)
        s.edge(mx + ux * (gap - r), my + uy * (gap - r), bx, by, r, color, width, arrow, dash)
        s.text(mx, my + 4.5 * scale, label, size, color, "middle", True)

    def boxed(
        mut self,
        mut s: Scene,
        e: Int,
        top: String,
        bottom: String,
        r: Float64,
        color: String,
        line: String,
        width: Float64,
        arrow: Float64,
        dash: String = "",
        size: Int = 8,
    ) -> Tuple[Float64, Float64, Float64]:
        """Draws the e-th edge added, in colour `line`, through a box of two lines
        in `color`, where the box overlaps fewest others. Returns the box's centre
        and half its width. Do not mix with `draw` in one Labeller."""
        var ax = self.x1[e]
        var ay = self.y1[e]
        var bx = self.x2[e]
        var by = self.y2[e]
        var n = sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay))
        var half = 0.3 * Float64(size) * Float64(max(top.count_codepoints(), bottom.count_codepoints())) + 4
        var tall = Float64(size) + 4

        var best = 0.5
        var cost = 1.0e18
        for step in range(29):
            # from the middle outwards
            var t = 0.5 + 0.025 * Float64((step + 1) // 2) * (1.0 if step % 2 else -1.0)
            var x = ax + t * (bx - ax)
            var y = ay + t * (by - ay)
            var here = 10.0 * abs(t - 0.5)
            here += 1000.0 * max(0.0, r + tall + 6 - min(t, 1.0 - t) * n)
            for i in range(len(self.px)):
                var over_x = 2 * half + 4 - abs(x - self.px[i])
                var over_y = 2 * tall + 4 - abs(y - self.py[i])
                if over_x > 0 and over_y > 0:
                    here += over_x * over_y
            for other in range(len(self.x1)):
                if other != e:
                    var near = _to_segment(x, y, self.x1[other], self.y1[other], self.x2[other], self.y2[other])
                    here += max(0.0, tall - near)
            if here < cost:
                best = t
                cost = here
        var mx = ax + best * (bx - ax)
        var my = ay + best * (by - ay)
        self.px.append(mx)
        self.py.append(my)

        var ux = (bx - ax) / n
        var uy = (by - ay) / n
        var gap = min(half / max(abs(ux), 0.001), tall / max(abs(uy), 0.001))
        s.line(ax + ux * r, ay + uy * r, mx - ux * gap, my - uy * gap, line, width, dash)
        s.edge(mx + ux * (gap - r), my + uy * (gap - r), bx, by, r, line, width, arrow, dash)
        var l = mx - half
        var right = mx + half
        var up = my - tall
        var down = my + tall
        s.path(String("M ", l, " ", up, " L ", right, " ", up, " L ", right, " ", down, " L ", l, " ", down, " L ", l, " ", up), line, width)
        s.text(mx, my - 2, top, size, color)
        s.text(mx, my + Float64(size), bottom, size, color)
        return (mx, my, half)
