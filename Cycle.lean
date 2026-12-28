import Typhoeus
import Typhoeus.Allies

namespace Squad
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
  cage : Nat := 0
  sheepReady : Nat := 0
  songReady : Nat := 0
  jueReady : Nat := 0
  sheepEnergy : Nat := 0
  songEnergy : Nat := 0
  jueEnergy : Nat := 0
  damage : Nat := 0
  shots : Nat := 0
  burstWeight : Nat := 0

def boost (p : Nat) (on : Bool) := if on then p else 0

-- 基础攻击 × 技能系数。攻击、法伤、易伤分组，组内相加。保留千分之一分。
def weight (s : Team) (atk rate bonus spell : Nat) (natural : Bool) : Nat :=
  let f := s.t.frame
  let a := 1000 + bonus + boost Liino.skill_atk_up (s.music > f)
  let v := 1000 + boost Ardelia.skill_rate_vul_base (s.fragile > f) +
    boost Ardelia.wp_spell_dmg_taken_up (s.dream > f) +
    boost Jue.link_rate_pre (natural && s.cage > f)
  atk * rate * a * (1000 + spell) * v / 1000000000

def spend (s : Team) (cost : Nat) : Option Team := do
  guard (s.t.sp ≥ cost)
  let back := boost Liino.atb_return (s.refund > s.t.frame)
  return { s with t := { s.t with sp := s.t.sp - cost + back }, refund := 0 }

def tyHit (s : Team) (r : Result) : Option Team := do
  let (t,h) ← r
  return { s with t, heavy := h.heavy && !s.broken && s.target.nature == 0
                  damage := s.damage + weight s baseAttack (h.directBP / 10) Data.weaponAtkPct
                    (spellBonusPermille s.t) true }

def step (s : Team) (m : Move) : Option Team := do
  let f := s.t.frame
  match m with
  | .sing =>
    let x ← spend s Liino.skillCost
    return { x with music := f + Liino.skill_music_duration
                    damage := s.damage + weight s Liino.baseAtk Liino.skill_display_atk_scale 0 0 false }
  | .ground => tyHit s (normal s.t false true false 0)
  | .sheep =>
    guard (s.heavy && f ≥ s.sheepReady)
    let rate := Ardelia.link_atk_scale + Ardelia.link_atk_scale_boom
    return { s with heavy := false, sheepReady := f + Ardelia.linkCD
                    sheepEnergy := s.sheepEnergy + Ardelia.link_usp
                    corrosion := f + Ardelia.link_duration_corrupt, abnormal := s.music > f
                    damage := s.damage + weight s Ardelia.baseAtk rate 0 0 true }
  | .songLink =>
    guard (s.music > f && s.abnormal && f ≥ s.songReady)
    return { s with songReady := f + Liino.linkCD, abnormal := false
                    songEnergy := s.songEnergy + Liino.link_usp
                    refund := f + Liino.atb_return_duration
                    damage := s.damage + weight s Liino.baseAtk Liino.link_display_atk_scale 0 0 false }
  | .dolly =>
    guard (f < s.corrosion)
    let x ← spend s Ardelia.skillCost
    return { x with corrosion := 0, abnormal := s.music > f, fragile := f + Ardelia.skill_duration_vul
                    dream := f + Ardelia.wp_duration
                    damage := s.damage + weight s Ardelia.baseAtk Ardelia.skill_atk_scale 0 0 true }
  | .jue =>
    -- 智形态：战技施加自然附着，立即接连携。爆炸在囹圄结束结算。
    guard (Jue.intellect + Jue.wp_wisd ≥ Jue.will && f ≥ s.jueReady)
    let x ← spend s Jue.skillCost
    let y := { x with target := { x.target with nature := x.target.nature + 1 }
                      cage := f + Jue.link_duration, jueReady := f + Jue.linkCD
                      jueEnergy := s.jueEnergy + Jue.link_usp }
    return { y with damage := s.damage +
                      weight s Jue.baseAtk Jue.skill_atk_scale_wisd Jue.wp_atk_up 0 true +
                      weight y Jue.baseAtk Jue.link_atk_scale_touch Jue.wp_atk_up Jue.wp_spell_dmg_up true }
  | .riseShot =>
    let x ← tyHit s (battle s.t)
    return { x with refund := 0, t := { x.t with sp := x.t.sp + boost Liino.atb_return (s.refund > f) } }
  | .reset => tyHit s (combo s.t)
  | .fire =>
    let e := { s.target with inside := s.t.field > 0 }
    let (t, [(target,h)]) ← shoot s.t [e] | none
    let x ← tyHit s (some (t,h))
    let b := weight s baseAttack (h.burstPct * 10) Data.weaponAtkPct (spellBonusPermille s.t) true
    return { x with target, shots := s.shots + 1
                    burstWeight := s.burstWeight + b * (100 + h.fieldBonus) / 100 }

def tick (s : Team) (dt : Nat) : Team :=
  let boom := s.t.frame < s.cage && s.cage ≤ s.t.frame + dt
  let extra := weight s Jue.baseAtk Jue.link_atk_scale_boom Jue.wp_atk_up Jue.wp_spell_dmg_up true
  { s with t := advance s.t dt, damage := s.damage + if boom then extra else 0 }

open Move

-- 预放只允许不需要敌方目标的战技。敌人出现时保留姿态，清除空场伤害。
structure Plan where
  preload : Option Move
  moves : List Move
  deriving Repr, BEq

def prepare (pre : Option Move) (lead : Nat) : Option Team := do
  match pre with
  | none => return {}
  | some m =>
    guard (m == sing || m == riseShot)
    let x ← step {} m
    let s := tick x lead
    return { s with damage := 0, t := { s.t with sp := 200 } }

structure Timing where
  gap : Nat := 15
  lead : Nat := 0
  -- 诀战技和连携为两个输入
  pairExtra : Nat := 15
  sheepDelay : Nat := 0
  deriving Inhabited

def run (p : Plan) (timing : Timing := {}) : Option Team := do
  let mut s ← prepare p.preload timing.lead
  for m in p.moves do
    let duration := timing.gap + (if m == jue then timing.pairExtra else 0) +
      (if m == sheep then timing.sheepDelay else 0)
    let x ← step (tick s duration) m
    s := { x with t := { x.t with sp := min 200 x.t.sp } }
  guard (s.sheepEnergy > 0 && s.jueEnergy > 0 && s.songEnergy > 0 && s.t.comboCD > 0 && s.t.air == 0)
  -- 仅等到最后一笔已建模的伤害，评分时再扣掉加载期。
  let last := tick s (s.cage - s.t.frame)
  return last

def insertions (m : Move) (xs : List Move) :=
  (List.range (xs.length + 1)).map fun i => xs.take i ++ [m] ++ xs.drop i

def variants (xs extra : List Move) :=
  extra.foldl (fun acc m => acc.flatMap (insertions m)) [xs]

def plans (n : Nat) : List Plan := Id.run do
  let air := List.replicate n fire ++ (if n == 5 then [] else [reset] ++ List.replicate 5 fire)
  let mut ps := #[]
  for finish in [[songLink], [songLink,dolly], [dolly,songLink]] do
    -- 空中重击触发羊。允许梨诺在腐蚀施加后、消耗前才开唱。
    for pre in [some riseShot, some sing, none] do
      let core := (if pre == some riseShot then [] else [riseShot]) ++ air ++ [sheep] ++ finish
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

def score (s : Team) (burstPermille : Nat) := s.damage + s.burstWeight * burstPermille / 1000

def candidates := [3,4,5].flatMap plans

structure Best where
  count : Nat := 0
  value : Nat := 0
  frames : Nat := 1
  plan : Plan := ⟨none,[]⟩
  deriving Repr

def search (ps : List Plan) (timing : Timing := {}) (burst := 1000) :=
  ps.foldl (fun (acc : Best) p =>
    match run p timing with
    | none => acc
    | some s =>
      let v := score s burst
      let dt := s.t.frame - timing.lead
      if v * acc.frames > acc.value * dt then ⟨acc.count+1,v,dt,p⟩
      else { acc with count := acc.count+1 }) {}

end Squad
