import Endfield.Team
import Endfield.Operators.Jue.Actions
import Endfield.Operators.Jue.Wisdom
import Endfield.Operators.Jue.Will

namespace Squad.Jue
open Typhoeus Damage

def isWisdom (s : Team) : Bool := s.jueIntellect.floor ≥ s.jueWill.floor

def hit (s : Team) (rate : Nat) (buff : Bool) :=
  let atk := Damage.attack baseAtk s.jueIntellect s.jueWill (pm wp_atk_up + musicBonus s) 0
  let c := context s true
  regular { c with bonuses := [pm (boost wp_spell_dmg_up (buff && isWisdom s))] } atk (pm rate)

-- 本轮动作块固定为先战技、后连携，目标从战技获得自然附着。
def castAndLink (s : Team) : Option Team := do
  let f := s.t.frame
  guard (f ≥ s.jueReady)
  let x ← spend s skillCost
  let layers := x.target.nature + 1
  let wise := isWisdom s
  guard (if wise then Wisdom.canLink true layers else Will.canLink layers)
  let y := { x with
    target := { x.target with nature := if wise then layers else Will.reapply layers }
    cage := f + if wise then Wisdom.cageFrames else Will.cageFrames
    jueFragile := if wise then Wisdom.fragile else Will.fragile s.jueWill
    jueReady := f + if wise then Wisdom.cooldown else Will.cooldown
    jueBuffUntil := if wise then f + wp_duration else 0
    jueEnergy := s.jueEnergy + link_usp }
  return { y with damage := s.damage +
                         hit s (if wise then Wisdom.skillRate else Will.skillRate) false +
                         hit y link_atk_scale_touch true }

end Squad.Jue
