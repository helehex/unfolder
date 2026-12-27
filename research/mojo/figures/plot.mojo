"""A small line plot: axes over whole steps, curves, and a legend."""

from figures.scene import Scene, INK


@fieldwise_init
struct Plot(Copyable, Movable):
    var left: Float64
    var floor: Float64
    """The y of the value 0, the bottom of the plot."""
    var step: Float64
    """The width of one step."""
    var unit: Float64
    """The height of 1."""
    var steps: Int
    var top: Int

    def x(self, t: Float64) -> Float64:
        return self.left + self.step * t

    def y(self, v: Float64) -> Float64:
        return self.floor - self.unit * v

    def axes(self, mut s: Scene, every: Int, title: String):
        """Grid lines every `every` up to `top`, and a tick every fourth step."""
        for v in range(0, self.top + 1, every):
            s.line(self.left, self.y(Float64(v)), self.x(Float64(self.steps)), self.y(Float64(v)), INK, 0.4, "1 5", 0.5)
            s.text(self.left - 8, self.y(Float64(v)) + 4, String(v), 11, INK, "end")
        for t in range(0, self.steps + 1, 4):
            s.text(self.x(Float64(t)), self.floor + 18, String(t), 11)
        s.text(self.x(Float64(self.steps) / 2), self.floor + 34, "step", 12)
        s.text(self.left - 20, self.y(Float64(self.top)) - 14, title, 13, INK, "start", True)

    def curve(self, mut s: Scene, values: List[Float64], colour: String, width: Float64, dash: String = ""):
        for t in range(len(values) - 1):
            s.line(self.x(Float64(t)), self.y(values[t]), self.x(Float64(t + 1)), self.y(values[t + 1]), colour, width, dash)


def key(mut s: Scene, x: Float64, y: Float64, words: String, colour: String, width: Float64, dash: String = ""):
    """One legend entry, on the text line at height y."""
    s.line(x, y - 4, x + 32, y - 4, colour, width, dash)
    s.text(x + 40, y, words, 12, INK, "start")
