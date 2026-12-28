import Endfield.Team
import Endfield.Operators.Jue.Actions

namespace Squad
open Typhoeus Damage

def jueHit (s : Team) (rate : Nat) (buff : Bool) :=
  let atk := Damage.attack Jue.baseAtk (Jue.mainStat + Jue.wp_wisd) Jue.subStat
    (pm Jue.wp_atk_up + musicBonus s) 0
  let c := context s true
  regular { c with bonuses := [pm (boost Jue.wp_spell_dmg_up buff)] } atk (pm rate)

def Jue.castAndLink (s : Team) : Option Team := do
  let f := s.t.frame
  -- 智形态：战技施加自然附着，立即接连携。爆炸在囹圄结束结算。
  guard (Jue.intellect + Jue.wp_wisd ≥ Jue.will && f ≥ s.jueReady)
  let x ← spend s Jue.skillCost
  let y := { x with target := { x.target with nature := x.target.nature + 1 }
                    cage := f + Jue.link_duration, jueReady := f + Jue.linkCD
                    jueEnergy := s.jueEnergy + Jue.link_usp }
  return { y with damage := s.damage +
                    jueHit s Jue.skill_atk_scale_wisd false +
                    jueHit y Jue.link_atk_scale_touch true }

end Squad
