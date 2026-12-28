import Endfield.Team
import Endfield.Operators.Ardelia.Actions

namespace Squad
open Typhoeus Damage

def sheepAtk (s : Team) :=
  Damage.attack Ardelia.baseAtk (Ardelia.mainStat + Ardelia.wp_wisd)
    (Ardelia.subStat * (1 + pm Ardelia.wp_second_attr_up)) (musicBonus s) 0

def Ardelia.link (s : Team) : Option Team := do
  let f := s.t.frame
  guard (s.heavy && f ≥ s.sheepReady)
  -- §2.1 强制腐蚀无初始异常伤害，只计技能本身。
  let rate := Ardelia.link_atk_scale + Ardelia.link_atk_scale_boom
  return { s with heavy := false, sheepReady := f + Ardelia.linkCD
                  sheepEnergy := s.sheepEnergy + Ardelia.link_usp
                  corrosion := f + Ardelia.link_duration_corrupt, abnormal := s.music > f
                  damage := s.damage + regular (context s true) (sheepAtk s) (pm rate) }

def Ardelia.cast (s : Team) : Option Team := do
  let f := s.t.frame
  guard (f < s.corrosion)
  let x ← spend s Ardelia.skillCost
  return { x with corrosion := 0, abnormal := s.music > f, fragile := f + Ardelia.skill_duration_vul
                  dream := f + Ardelia.wp_duration
                  damage := s.damage + regular (context s true) (sheepAtk s) (pm Ardelia.skill_atk_scale) }

end Squad
