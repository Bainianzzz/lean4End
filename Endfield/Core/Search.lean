namespace RotationSearch

def insertions (m : α) (xs : List α) :=
  (List.range (xs.length + 1)).map fun i => xs.take i ++ [m] ++ xs.drop i

def variants (xs extra : List α) :=
  extra.foldl (fun acc m => acc.flatMap (insertions m)) [xs]

structure Best (α : Type) where
  count : Nat := 0
  value : Nat := 0
  frames : Nat := 1
  plan : Option α := none
  deriving Repr

-- 评分器排除非法路线，返回总伤害与耗时帧数。并列时保留首条。
def maximize (ps : List α) (evaluate : α → Option (Nat × Nat)) : Best α :=
  ps.foldl (fun (acc : Best α) p =>
    match evaluate p with
    | none | some (_, 0) => acc
    | some (v, dt) =>
      if acc.plan.isNone || v * acc.frames > acc.value * dt then ⟨acc.count+1,v,dt,some p⟩
      else { acc with count := acc.count+1 }) {}

end RotationSearch
