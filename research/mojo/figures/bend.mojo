"""Curved edges, for the ones a straight line would draw through a node."""

from figures.scene import Scene


def passes_through(
    x: List[Float64], y: List[Float64], a: Int, b: Int, r: Float64
) -> Bool:
    """The straight edge a - b would cross a node it does not join."""
    var dx = x[b] - x[a]
    var dy = y[b] - y[a]
    for i in range(len(x)):
        if i == a or i == b:
            continue
        var t = ((x[i] - x[a]) * dx + (y[i] - y[a]) * dy) / (dx * dx + dy * dy)
        t = max(0.0, min(1.0, t))
        var ex = x[a] + t * dx - x[i]
        var ey = y[a] + t * dy - y[i]
        if ex * ex + ey * ey < 4 * r * r:
            return True
    return False


def curve(
    mut s: Scene, ax: Float64, ay: Float64, cx: Float64, cy: Float64,
    bx: Float64, by: Float64, r: Float64, color: String,
):
    """An arrow from node to node, rim to rim, bent towards (cx, cy)."""
    var n = ((cx - ax) * (cx - ax) + (cy - ay) * (cy - ay)) ** 0.5
    var m = ((bx - cx) * (bx - cx) + (by - cy) * (by - cy)) ** 0.5
    var ux = (bx - cx) / m
    var uy = (by - cy) / m
    var ex = bx - r * ux
    var ey = by - r * uy
    s.path(
        String("M", ax + r * (cx - ax) / n, " ", ay + r * (cy - ay) / n, " Q", cx, " ", cy, " ", ex, " ", ey),
        color, 1.0,
    )
    s.head(ex, ey, ux, uy, color, 8.0)
