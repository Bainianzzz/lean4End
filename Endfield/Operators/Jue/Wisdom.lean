import Endfield.Operators.Jue.Data

namespace Squad.Jue.Wisdom

-- 阵诀·智。自然附着一层可触发，其他法术附着需达到两层。
def canLink (natural : Bool) (layers : Nat) : Bool :=
  layers ≥ (if natural then 1 else 2)

def skillRate := skill_atk_scale_wisd
def cooldown := linkCD - wisdomReduction
def cageFrames := link_duration
def fragile : Rat := link_rate_pre / 1000

-- 战技打中已有囹圄时提前引爆，额外多段伤害按总倍率记录。
structure Detonation where
  refund : Nat := link_atb_return_wisd
  explosion : Nat := link_atk_scale_boom
  delayed : Nat := link_display_atk_scale_laser_wisd
  fragileFrames : Nat := link_duration_wisd

def detonate (remaining : Nat) : Option Detonation :=
  if remaining > 0 then some {} else none

end Squad.Jue.Wisdom
