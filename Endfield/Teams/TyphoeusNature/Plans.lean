import Endfield.Teams.TyphoeusNature.Cycle
import Endfield.Core.Search

namespace Squad.TyphoeusNature
open Move RotationSearch

def plans (n : Nat) : List Plan := Id.run do
  let air := List.replicate n fire ++ (if n == 5 then [] else [reset] ++ List.replicate 5 fire)
  let mut ps := #[]
  for finish in [[songLink], [songLink,dolly], [dolly,songLink]] do
    -- 空中重击触发羊。允许梨诺在腐蚀施加后、消耗前才开唱。
    for pre in [some sing, none] do
      let core := [riseShot] ++ air ++ [sheep] ++ finish
      for xs in variants core (if pre == some sing then [jue] else [sing,jue]) do
        for ys in (if n == 5 then insertions reset xs else [xs]) do
          ps := ps.push ⟨pre,ys⟩
  if n == 5 then return ps.toList
  -- 地面重击开局。预唱或战斗内开唱，比较有无艾尔黛拉战技。
  for pre in [some sing, none] do
    let base := List.replicate 5 ground ++ [sheep]
    for extra in [[songLink,jue], [songLink,jue,dolly]] do
      for xs in variants (riseShot :: air) extra do
        ps := ps.push ⟨pre,(if pre == none then [sing] else []) ++ base ++ xs⟩
  return ps.toList

-- 只在完整路线结算时转成千分之一伤害。
def score (s : Team) := (s.damage * 1000).floor.toNat

-- 实测可衔接的 5+4。未把未经确认的 5+5 计入候选。
def followups : List Plan :=
  [some sing, none].flatMap fun pre =>
  [[songLink], [songLink,dolly], [dolly,songLink]].flatMap fun finish =>
  let core := [riseShot] ++ List.replicate 5 fire ++ [reset,jue] ++ List.replicate 4 fire ++ [sheep] ++ finish
  (if pre == some sing then [core] else insertions sing core).map fun xs => ⟨pre,xs⟩

def candidates := [3,4,5].flatMap plans ++ followups

def search (ps : List Plan) (timing : Timing := {}) (fromContact := false) :=
  maximize ps fun p => do
    let s ← run p timing
    return (score s, if fromContact then s.t.frame else s.t.frame - timing.margin)

end Squad.TyphoeusNature
