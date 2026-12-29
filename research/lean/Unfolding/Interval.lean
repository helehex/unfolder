/-!
The **interval** between two events (`docs/rule/causal.md`, "Spacetime").

The past of an event is a set of events, and causes come first, so a longest chain can be
taken in any part of it. Between the pasts `P` and `Q`, the directed distance `a` is the
longest chain in `P` outside `Q`. It obeys the triangle inequality, so `a + b`, with `b`
the same from `Q`, is a metric: what a spacelike interval needs. Nothing about the
unfolding is used, only that a part of a chain is a chain.
-/

namespace Unfolding
namespace Interval

variable {α : Type} (lt : α → α → Prop)

/-- A chain of the set `P` outside the set `Q`. -/
def Chain (P Q : α → Prop) (c : List α) : Prop :=
  c.Pairwise lt ∧ ∀ e ∈ c, P e ∧ ¬Q e

/-- No chain of `P` outside `Q` is longer than `n`. -/
def AtMost (P Q : α → Prop) (n : Nat) : Prop :=
  ∀ c, Chain lt P Q c → c.length ≤ n

/-- The triangle inequality: `a(P,R) ≤ a(P,Q) + a(Q,R)`. -/
theorem triangle {P Q R : α → Prop} {m n : Nat}
    (hPQ : AtMost lt P Q m) (hQR : AtMost lt Q R n) : AtMost lt P R (m + n) := by
  intro c ⟨sorted, inside⟩
  classical
  have inQ : Chain lt Q R (c.filter fun e => decide (Q e)) := by
    refine ⟨sorted.filter _, fun e he => ?_⟩
    rw [List.mem_filter] at he
    exact ⟨of_decide_eq_true he.2, (inside e he.1).2⟩
  have outQ : Chain lt P Q (c.filter fun e => !decide (Q e)) := by
    refine ⟨sorted.filter _, fun e he => ?_⟩
    rw [List.mem_filter] at he
    exact ⟨(inside e he.1).1, by simpa using he.2⟩
  have h₁ := hQR _ inQ
  have h₂ := hPQ _ outQ
  have split : c.length = (c.filter fun e => decide (Q e)).length
      + (c.filter fun e => !decide (Q e)).length := by
    rw [← List.countP_eq_length_filter, ← List.countP_eq_length_filter]
    simpa using List.length_eq_countP_add_countP (l := c) fun e => decide (Q e)
  omega

/-- `a(P,Q) = 0` exactly when `P` is inside `Q`: the causal order is where the
directed distance vanishes. -/
theorem zero_iff {P Q : α → Prop} : AtMost lt P Q 0 ↔ ∀ e, P e → Q e := by
  constructor
  · intro h e he
    refine Classical.byContradiction fun hq => ?_
    have := h [e] ⟨List.pairwise_singleton _ _, by simp [he, hq]⟩
    simp at this
  · intro h c ⟨_, inside⟩
    cases c with
    | nil => simp
    | cons e _ =>
      have := inside e (by simp)
      exact absurd (h e this.1) this.2

end Interval
end Unfolding
