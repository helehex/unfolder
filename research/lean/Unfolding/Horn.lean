/-!
Causal pasts as proofs in a Horn program (`docs/rule/proofs.md`).

A clause `rule a body` reads: the event a can happen if every event of `body` has.
`time` puts every cause before what needs it. A set is supported if each of its events
has a clause inside it: the causal pasts of a walk are the smallest supported sets
holding its moves.
-/

namespace Unfolding
namespace Horn

variable {α : Type} (rule : α → List α → Prop)

/-- Every event of S has a clause with its body in S. -/
def Supported (S : α → Prop) : Prop :=
  ∀ a, S a → ∃ body, rule a body ∧ ∀ b ∈ body, S b

/-- What can happen in a history that never does x. -/
inductive Without (x : α) : α → Prop
  | by_rule {a : α} {body : List α} : a ≠ x → rule a body → (∀ b ∈ body, Without x b) → Without x a

theorem without_supported (x : α) : Supported rule (Without rule x) := by
  intro a h
  cases h with
  | by_rule _ r all => exact ⟨_, r, all⟩

theorem without_ne {x a : α} (h : Without rule x a) : a ≠ x := by
  cases h with
  | by_rule ne _ _ => exact ne

/-- With causes earlier, a supported set leaving x out is made of events derivable without x. -/
theorem without_of_supported (time : α → Nat)
    (earlier : ∀ a body, rule a body → ∀ b ∈ body, time b < time a)
    {S : α → Prop} (sup : Supported rule S) {x : α} (out : ¬ S x) :
    ∀ a, S a → Without rule x a := by
  have step : ∀ n a, time a < n → S a → Without rule x a := by
    intro n
    induction n with
    | zero => exact fun a h => absurd h (Nat.not_lt_zero _)
    | succ n ih =>
      intro a lt ha
      obtain ⟨body, r, all⟩ := sup a ha
      refine .by_rule (fun e => out (e ▸ ha)) r fun b hb => ih b ?_ (all b hb)
      exact Nat.lt_of_lt_of_le (earlier a body r b hb) (Nat.le_of_lt_succ lt)
  exact fun a ha => step (time a + 1) a (Nat.lt_succ_self _) ha

/-- **Necessary causes need no search over pasts**: the goals have a supported set
leaving x out exactly when each of them can be derived without x. -/
theorem avoidable_iff (time : α → Nat)
    (earlier : ∀ a body, rule a body → ∀ b ∈ body, time b < time a)
    (goals : α → Prop) (x : α) :
    (∃ S, Supported rule S ∧ (∀ g, goals g → S g) ∧ ¬ S x) ↔ ∀ g, goals g → Without rule x g := by
  constructor
  · intro ⟨_, sup, has, out⟩ g hg
    exact without_of_supported rule time earlier sup out g (has g hg)
  · intro all
    exact ⟨_, without_supported rule x, all, fun h => without_ne rule h rfl⟩

/-- **Past cones**: every past of a that leaves x out is impossible exactly when x is a
itself, or every clause of a names something that needs x. So what all pasts hold follows
from the causes', intersected over the clauses of the unions over their bodies. -/
theorem needs_iff (x a : α) :
    ¬ Without rule x a ↔ a = x ∨ ∀ body, rule a body → ∃ b ∈ body, ¬ Without rule x b := by
  constructor
  · intro needs
    refine Classical.byCases Or.inl fun ne => Or.inr fun body r => ?_
    refine Classical.byContradiction fun none => needs (.by_rule ne r fun b hb => ?_)
    exact Classical.byContradiction fun n => none ⟨b, hb, n⟩
  · intro h w
    cases w with
    | by_rule ne r all =>
      cases h with
      | inl e => exact ne e
      | inr every =>
        obtain ⟨b, hb, n⟩ := every _ r
        exact n (all b hb)

end Horn
end Unfolding
