import Endfield.Operators.Typhoeus.Model
import Endfield.Operators.Jue.Model
import Endfield.Operators.Ardelia.Model
import Endfield.Operators.Liino.Model

namespace Squad.TyphoeusNature
open Typhoeus
inductive Move where
  | sing | ground | sheep | songLink | dolly | jue | riseShot | fire | reset
  deriving Repr, BEq

-- 单目标。计时器存绝对到期帧。每名队友的连携在本次循环至多用一次。
structure Team where
  t : State := { sp := 200 }
  target : Target := {}
  broken : Bool := false
  heavy : Bool := false
  music : Nat := 0
  corrosion : Nat := 0
  abnormal : Bool := false
  refund : Nat := 0
  fragile : Nat := 0
  dream : Nat := 0
  jueIntellect : Rat := Jue.mainStat + Jue.wp_wisd
  jueWill : Rat := Jue.subStat
  jueFragile : Rat := Damage.pm Jue.link_rate_pre
  jueBuffUntil : Nat := 0
  cage : Nat := 0
  sheepReady : Nat := 0
  songReady : Nat := 0
  jueReady : Nat := 0
  sheepEnergy : Nat := 0
  songEnergy : Nat := 0
  jueEnergy : Nat := 0
  damage : Rat := 0
  shots : Nat := 0


def boost (p : Nat) (on : Bool) := if on then p else 0

open Damage

def musicBonus (s : Team) := pm (boost Liino.skill_atk_up (s.music > s.t.frame))

-- 队伍事件只负责选出命中时适用的效果，乘区规则统一由 Damage 处理。
def context (s : Team) (natural : Bool) : Context :=
  let f := s.t.frame
  let age := f - (s.corrosion - Ardelia.link_duration_corrupt)
  let shred := if f < s.corrosion then Damage.corrosion .one 0 (age / Data.fps) else 0
  { fragile := [pm (boost Ardelia.skill_rate_vul_base (s.fragile > f)),
                (if natural && s.cage > f then s.jueFragile else 0)]
    vulnerable := [pm (boost Ardelia.wp_spell_dmg_taken_up (s.dream > f))]
    resistance := .enemy (-shred) 0 }

def spend (s : Team) (cost : Nat) : Option Team := do
  guard (s.t.sp ≥ cost)
  let back := boost Liino.atb_return (s.refund > s.t.frame)
  return { s with t := { s.t with sp := s.t.sp - cost + back }, refund := 0 }

end Squad.TyphoeusNature
