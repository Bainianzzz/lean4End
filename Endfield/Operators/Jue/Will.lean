import Endfield.Operators.Jue.Data

namespace Squad.Jue.Will

-- 阵诀·意。任意法术附着均可触发，连携再次施加同种附着。
def canLink (layers : Nat) : Bool := layers > 0
def reapply (layers : Nat) := if canLink layers then layers + 1 else 0
def skillRate := skill_atk_scale_will
def cooldown := linkCD
def cageFrames := link_duration_will

-- 每点意志增加 0.0125%，保持精度到百万分之一。
def fragile (points : Rat) : Rat :=
  link_rate_pre / 1000 + min (max 0 points * willExtraPPM) willCapPPM / 1000000

end Squad.Jue.Will
