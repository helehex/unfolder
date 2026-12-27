"""The HiGHS linear-programming solver (https://highs.dev), called through its C
interface. It only proposes multipliers: certificate.mojo checks them exactly,
so no result depends on the solver being right.

The library is found at $HIGHS_LIB, or build/highs/lib/libhighs.so
(`mojo run tasks.mojo highs` puts it there).
"""

from std.ffi import OwnedDLHandle
from std.os import getenv

comptime INFINITY = 1.0e30
comptime OPTIMAL = 7


struct Highs(Movable):
    var lib: OwnedDLHandle
    var model: Int

    def __init__(out self) raises:
        self.lib = OwnedDLHandle(getenv("HIGHS_LIB", "build/highs/lib/libhighs.so"))
        self.model = self.lib.get_function[Int]("Highs_create")()
        var option = String("output_flag\0")
        _ = self.lib.get_function[Int32]("Highs_setBoolOptionValue")(self.model, option.unsafe_ptr(), Int32(0))

    def __deinit__(deinit self):
        try:
            self.lib.get_function[NoneType]("Highs_destroy")(self.model)
        except:
            pass

    def add_column(mut self, cost: Float64, lower: Float64, upper: Float64, rows: List[Int32], values: List[Float64]) raises:
        _ = self.lib.get_function[Int32]("Highs_addCol")(
            self.model, cost, lower, upper, Int32(len(rows)), rows.unsafe_ptr(), values.unsafe_ptr()
        )

    def add_row(mut self, lower: Float64, upper: Float64, columns: List[Int32], values: List[Float64]) raises:
        _ = self.lib.get_function[Int32]("Highs_addRow")(
            self.model, lower, upper, Int32(len(columns)), columns.unsafe_ptr(), values.unsafe_ptr()
        )

    def maximize(mut self) raises:
        _ = self.lib.get_function[Int32]("Highs_changeObjectiveSense")(self.model, Int32(-1))

    def set_bounds(mut self, column: Int, lower: Float64, upper: Float64) raises:
        _ = self.lib.get_function[Int32]("Highs_changeColBounds")(self.model, Int32(column), lower, upper)

    def columns(self) raises -> Int:
        return Int(self.lib.get_function[Int32]("Highs_getNumCol")(self.model))

    def rows(self) raises -> Int:
        return Int(self.lib.get_function[Int32]("Highs_getNumRow")(self.model))

    def solve(mut self) raises -> Bool:
        """True when an optimum was found."""
        _ = self.lib.get_function[Int32]("Highs_run")(self.model)
        return Int(self.lib.get_function[Int32]("Highs_getModelStatus")(self.model)) == OPTIMAL

    def objective(self) raises -> Float64:
        return self.lib.get_function[Float64]("Highs_getObjectiveValue")(self.model)

    def solution(self, mut primal: List[Float64], mut row_dual: List[Float64]) raises:
        var n = self.columns()
        var m = self.rows()
        primal = List[Float64](length=n, fill=0.0)
        var column_dual = List[Float64](length=n, fill=0.0)
        var row_value = List[Float64](length=m, fill=0.0)
        row_dual = List[Float64](length=m, fill=0.0)
        _ = self.lib.get_function[Int32]("Highs_getSolution")(
            self.model, primal.unsafe_ptr(), column_dual.unsafe_ptr(), row_value.unsafe_ptr(), row_dual.unsafe_ptr()
        )
