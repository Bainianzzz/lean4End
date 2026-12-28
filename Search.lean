import Cycle
open Squad Squad.Move

def five : Plan := ⟨some riseShot, [sing,jue] ++ List.replicate 5 fire ++ [sheep,reset,songLink]⟩
def nine : Plan := ⟨some riseShot, [sing] ++ List.replicate 4 fire ++
  [jue,reset] ++ List.replicate 5 fire ++ [sheep,songLink]⟩

def report (p : Plan) (timing : Timing := {}) :=
  (run p timing).map fun s => (score s 1000, s.t.frame - timing.lead, s.t.sp, s.t.usp, s.shots)

#eval (candidates.length, search candidates)
#eval [five,nine].map fun p => (report p, report p { sheepDelay := 15 })
#eval search candidates { sheepDelay := 15 }
#eval search (candidates.filter fun p => p.moves.contains dolly)
#eval search (candidates.filter fun p => p.preload != some riseShot)

-- 分数交叉相乘，避免近似除法改变排名。
def bounded (p : Plan) : Bool :=
  match run p with
  | none => true
  | some s => score s 1000 * 165 ≤ 33747904 * s.t.frame

theorem upper : candidates.all bounded = true := by native_decide

theorem attained : candidates.contains five = true ∧
    report five = some (33747904,165,98,22,5) := by native_decide

theorem best_of_candidates (p : Plan) (member : p ∈ candidates)
    (s : Team) (legal : run p = some s) :
    score s 1000 * 165 ≤ 33747904 * s.t.frame := by
  have h := List.all_eq_true.mp upper p member
  simpa [bounded, legal] using h

#guard (prepare (some sing) 0).map (·.t.sp) == some 200
#guard (prepare (some riseShot) 0).map (·.damage) == some 0
#guard (prepare (some jue) 0).isNone
#guard (run ⟨none,[sing,ground,ground,ground,ground,ground,sheep,dolly,songLink,
  riseShot,fire,fire,fire,jue,fire,reset,fire,fire,fire,fire,fire]⟩).isNone
#guard (step {} .sheep).isNone
#guard (step { music := 20 } .songLink).isNone
#guard (step { corrosion := 0 } .dolly).isNone
#guard (step { t := { sp := 99 } } .jue).isNone

def delayed : Plan := ⟨some riseShot, [sing,fire,fire,fire,jue,fire,reset] ++
  List.replicate 5 fire ++ [sheep,songLink]⟩
#guard report delayed { sheepDelay := 15 } == some (45939972,240,98,22,9)
#guard report nine == some (46018888,225,98,22,9)
