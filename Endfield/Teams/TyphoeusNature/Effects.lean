import Endfield.Teams.TyphoeusNature.State

namespace Squad.TyphoeusNature
open Typhoeus Damage

def liinoSing (s : Team) : Option Team := do
  let f := s.t.frame
  let x ← spend s Liino.skillCost
  return { x with music := f + Liino.skill_music_duration
                  damage := s.damage + regular (context s false) (Liino.panelAttack (musicBonus s)) (pm Liino.skill_display_atk_scale) }

def liinoLink (s : Team) : Option Team := do
  let f := s.t.frame
  guard (Liino.canLink (s.music > f) s.abnormal s.songReady f)
  return { s with songReady := f + Liino.linkCD, abnormal := false
                  songEnergy := s.songEnergy + Liino.link_usp
                  refund := f + Liino.atb_return_duration
                  damage := s.damage + regular (context s false) (Liino.panelAttack (musicBonus s)) (pm Liino.link_display_atk_scale) }

def ardeliaLink (s : Team) : Option Team := do
  let f := s.t.frame
  guard (Ardelia.canLink s.heavy s.sheepReady f)
  -- §2.1 强制腐蚀无初始异常伤害，只计技能本身。
  let rate := Ardelia.link_atk_scale + Ardelia.link_atk_scale_boom
  return { s with heavy := false, sheepReady := f + Ardelia.linkCD
                  sheepEnergy := s.sheepEnergy + Ardelia.link_usp
                  corrosion := f + Ardelia.link_duration_corrupt, abnormal := s.music > f
                  damage := s.damage + regular (context s true) (Ardelia.panelAttack (musicBonus s)) (pm rate) }

def ardeliaCast (s : Team) : Option Team := do
  let f := s.t.frame
  guard (f < s.corrosion)
  let x ← spend s Ardelia.skillCost
  return { x with corrosion := 0, abnormal := s.music > f, fragile := f + Ardelia.skill_duration_vul
                  dream := f + Ardelia.wp_duration
                  damage := s.damage + regular (context s true) (Ardelia.panelAttack (musicBonus s)) (pm Ardelia.skill_atk_scale) }

open Squad.Jue

def jueHit (s : Team) := Jue.hit s.jueIntellect s.jueWill (musicBonus s) (context s true)

-- 本轮动作块固定为先战技、后连携，目标从战技获得自然附着。
def jueCastAndLink (s : Team) : Option Team := do
  let f := s.t.frame
  guard (f ≥ s.jueReady)
  let x ← spend s skillCost
  let layers := x.target.nature + 1
  let wise := isWisdom s.jueIntellect s.jueWill
  guard (if wise then Wisdom.canLink true layers else Will.canLink layers)
  let y := { x with
    target := { x.target with nature := if wise then layers else Will.reapply layers }
    cage := f + if wise then Wisdom.cageFrames else Will.cageFrames
    jueFragile := if wise then Wisdom.fragile else Will.fragile s.jueWill
    jueReady := f + if wise then Wisdom.cooldown else Will.cooldown
    jueBuffUntil := if wise then f + wp_duration else 0
    jueEnergy := s.jueEnergy + link_usp }
  return { y with damage := s.damage +
                         jueHit s (if wise then Wisdom.skillRate else Will.skillRate) false +
                         jueHit y link_atk_scale_touch true }

def tyHit (s : Team) (r : Result) : Option Team := do
  let (t,h) ← r
  return { s with t, heavy := s.heavy || (h.heavy && !s.broken && s.target.nature == 0)
                  damage := s.damage + (resolve s.t h (context s true) .other (musicBonus s)).total }

def step (s : Team) (m : Move) : Option Team := do
  let f := s.t.frame
  match m with
  | .sing => liinoSing s
  | .ground => tyHit s (normal s.t false true false 0)
  | .sheep => ardeliaLink s
  | .songLink => liinoLink s
  | .dolly => ardeliaCast s
  | .jue => jueCastAndLink s
  | .riseShot =>
    let x ← tyHit s (battle s.t)
    return { x with refund := 0, t := { x.t with sp := x.t.sp + boost Liino.atb_return (s.refund > f) } }
  | .reset => tyHit s (combo s.t)
  | .fire =>
    let e := { s.target with inside := s.t.field > 0 }
    let (t, [(target,h)]) ← shoot s.t [e] | none
    let x ← tyHit s (some (t,h))
    return { x with target, shots := s.shots + 1 }

def tick (s : Team) (dt : Nat) : Team :=
  let boom := s.t.frame < s.cage && s.cage ≤ s.t.frame + dt
  let extra := if boom then
    let atBoom := { s with t := advance s.t (s.cage - s.t.frame) }
    jueHit atBoom Jue.link_atk_scale_boom (s.jueBuffUntil > s.cage)
    else 0
  { s with t := advance s.t dt, damage := s.damage + extra }

end Squad.TyphoeusNature
