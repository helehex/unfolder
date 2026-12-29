/-!
**What a jump costs does not matter** (`docs/rule/causal.md`, "What a jump costs").

Let a step take one tick and a jump `c`. A node's label lists a time for each of its
jumps, and a jump adds `c` where a step adds one, so entry `i` is the steps taken by
then plus `c` for each of the `i` jumps. Changing `c` therefore renames the nodes, one
to one (`relabel_injective`): nodes are the same or not whatever `c` is. And a path of
moves only jumps upwards, so its number of jumps is fixed by its ends, and `c` only
adds that number times `c` to its length (`ticks_eq`).
-/

namespace Unfolding
namespace JumpCost

/-- The label when each jump costs `c` more ticks, from the label when it costs none:
entry `i`, counting from 1, gains `c * i`. `n` is the number of entries before. -/
def relabel (c n : Nat) : List Nat → List Nat
  | [] => []
  | x :: l => (x + c * (n + 1)) :: relabel c (n + 1) l

theorem relabel_injective (c n : Nat) {a b : List Nat} (h : relabel c n a = relabel c n b) :
    a = b := by
  induction a generalizing b n with
  | nil => cases b <;> simp [relabel] at h ⊢
  | cons x a ih =>
    cases b with
    | nil => simp [relabel] at h
    | cons y b =>
      simp only [relabel, List.cons.injEq] at h
      rw [show x = y by omega, ih (n + 1) h.2]

/-- The level after a path of moves from level `k`: a move is `true` for a jump. -/
def level (k : Nat) : List Bool → Nat
  | [] => k
  | j :: path => level (if j then k + 1 else k) path

/-- The ticks a path takes when a jump costs `c`. -/
def ticks (c : Nat) : List Bool → Nat
  | [] => 0
  | j :: path => (if j then c else 1) + ticks c path

/-- Its steps, plus `c` for each level gained: between two nodes, `c` adds the same to
every path. -/
theorem ticks_eq (c k : Nat) (path : List Bool) :
    ticks c path + c * k = ticks 0 path + c * level k path := by
  induction path generalizing k with
  | nil => simp [ticks, level]
  | cons j path ih =>
    cases j
    · have := ih k
      simp [ticks, level]
      omega
    · have := ih (k + 1)
      simp [ticks, level, Nat.mul_add] at this ⊢
      omega

end JumpCost
end Unfolding
