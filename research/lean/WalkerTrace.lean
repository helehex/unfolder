import Unfolding.Walker

/-!
Replays walks on the walker model of `Unfolding/Walker.lean`, for comparison with the Mojo
walker (`mojo/trace_walker.mojo`). Each line of input is the choices of one walk; the line
of output lists the open nodes before each choice and after the last, then the label.
-/

open Unfolding.Walking

def nodes (l : List Nat) : String := " ".intercalate (l.map toString)

def replay (choices : List Nat) : String :=
  let (w, out) := choices.foldl (init := (Walker.init, ([] : List String)))
    fun (w, out) i =>
      let (w, opened) := w.moves
      (w.take opened i, nodes opened :: out)
  let (w, opened) := w.moves
  ";".intercalate (nodes opened :: out).reverse ++ "|" ++ nodes w.label

partial def main : IO Unit := do
  let input ← IO.getStdin
  let output ← IO.getStdout
  repeat
    let line ← input.getLine
    if line.isEmpty then break
    let choices := ((line.trimAscii.toString.splitOn " ").filterMap String.toNat?)
    output.putStrLn (replay choices)
