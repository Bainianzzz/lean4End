import Endfield.Teams.TyphoeusNature.Plans
namespace Squad.TyphoeusNature
open Move

def five : Plan := ⟨some sing, [riseShot,jue] ++ List.replicate 5 fire ++ [sheep,reset,songLink]⟩
def nine : Plan := ⟨some sing, [riseShot] ++ List.replicate 4 fire ++
  [jue,reset] ++ List.replicate 5 fire ++ [sheep,songLink]⟩

def fiveFour : Plan := ⟨some sing, [riseShot] ++ List.replicate 5 fire ++
  [reset,jue] ++ List.replicate 4 fire ++ [sheep,songLink]⟩

def report (p : Plan) (timing : Timing := {}) :=
  (run p timing).map fun s => (score s, s.t.frame - timing.margin, s.t.sp, s.t.usp, s.shots)

#eval (candidates.length, search candidates)
#eval [five,nine,fiveFour].map fun p => (report p, report p { sheepDelay := 15 })
#eval [1,7,14,15].map fun delay => report fiveFour { cancelAfter := delay }
#eval search candidates {} true

-- 分数交叉相乘，避免近似除法改变排名。
def bounded (p : Plan) : Bool :=
  match run p with
  | none => true
  | some s => score s * 379 ≤ 145047943 * (s.t.frame - Timing.margin {})

theorem upper : candidates.all bounded = true := by native_decide

theorem attained : candidates.contains fiveFour = true ∧
    report fiveFour = some (145047943,379,23,22,9) := by native_decide

theorem best_of_candidates (p : Plan) (member : p ∈ candidates)
    (s : Team) (legal : run p = some s) :
    score s * 379 ≤ 145047943 * (s.t.frame - Timing.margin {}) := by
  have h := List.all_eq_true.mp upper p member
  simpa [bounded, legal] using h

#guard (prepare (some sing) 0).map (·.t.sp) == some 200
#guard (prepare (some riseShot) 90).isNone
#guard (prepare none 90).map (·.t.frame) == some 90
#guard (prepare (some sing) 90).map (fun s => (s.t.frame,s.t.sp,s.damage,s.music - s.t.frame)) ==
  some (90,200,0,Liino.skill_music_duration - 90)
#guard report nine { margin := 0 } == report nine
#guard (run nine).map (·.t.frame) == some 503
#guard (run nine { margin := Liino.skill_music_duration }).isNone
#guard (prepare (some jue) 0).isNone
#guard (run ⟨none,[sing,ground,ground,ground,ground,ground,sheep,dolly,songLink,
  riseShot,fire,fire,fire,jue,fire,reset,fire,fire,fire,fire,fire]⟩).isNone
#guard (step {} .sheep).isNone
#guard (step { music := 20 } .songLink).isNone
#guard (step { corrosion := 0 } .dolly).isNone
#guard (step { t := { sp := 99 } } .jue).isNone

#guard report nine == some (145929647,413,23,22,9)
#guard (report fiveFour { cancelAfter := 14 }).isSome
#guard (report fiveFour { cancelAfter := 15 }).isNone
#guard (report fiveFour { cancelAfter := 0 }).isSome

end Squad.TyphoeusNature
