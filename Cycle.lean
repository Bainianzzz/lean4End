import Typhoeus.Damage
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
                pm (boost Jue.link_rate_pre (natural && s.cage > f))]
    vulnerable := [pm (boost Ardelia.wp_spell_dmg_taken_up (s.dream > f))]
    resistance := .enemy (-shred) 0 }

def liinoAtk (s : Team) :=
  Damage.attack Liino.baseAtk ((Liino.mainStat + Liino.wp_will : Rat) * (1 + pm Liino.wp_primary_attr_up))
    Liino.subStat (musicBonus s) 0

def sheepAtk (s : Team) :=
  Damage.attack Ardelia.baseAtk (Ardelia.mainStat + Ardelia.wp_wisd)
    (Ardelia.subStat * (1 + pm Ardelia.wp_second_attr_up)) (musicBonus s) 0

def jueHit (s : Team) (rate : Nat) (buff : Bool) :=
  let atk := Damage.attack Jue.baseAtk (Jue.mainStat + Jue.wp_wisd) Jue.subStat
    (pm Jue.wp_atk_up + musicBonus s) 0
  let c := context s true
  regular { c with bonuses := [pm (boost Jue.wp_spell_dmg_up buff)] } atk (pm rate)

def spend (s : Team) (cost : Nat) : Option Team := do
  guard (s.t.sp ≥ cost)
  let back := boost Liino.atb_return (s.refund > s.t.frame)
  return { s with t := { s.t with sp := s.t.sp - cost + back }, refund := 0 }

def tyHit (s : Team) (r : Result) : Option Team := do
  let (t,h) ← r
  return { s with t, heavy := s.heavy || (h.heavy && !s.broken && s.target.nature == 0)
                  damage := s.damage + (resolve s.t h (context s true) .other (musicBonus s)).total }

def step (s : Team) (m : Move) : Option Team := do
  let f := s.t.frame
  match m with
  | .sing =>
    let x ← spend s Liino.skillCost
    return { x with music := f + Liino.skill_music_duration
                    damage := s.damage + regular (context s false) (liinoAtk s) (pm Liino.skill_display_atk_scale) }
  | .ground => tyHit s (normal s.t false true false 0)
  | .sheep =>
    guard (s.heavy && f ≥ s.sheepReady)
    -- §2.1 强制腐蚀无初始异常伤害，只计技能本身。
    let rate := Ardelia.link_atk_scale + Ardelia.link_atk_scale_boom
    return { s with heavy := false, sheepReady := f + Ardelia.linkCD
                    sheepEnergy := s.sheepEnergy + Ardelia.link_usp
                    corrosion := f + Ardelia.link_duration_corrupt, abnormal := s.music > f
                    damage := s.damage + regular (context s true) (sheepAtk s) (pm rate) }
  | .songLink =>
    guard (s.music > f && s.abnormal && f ≥ s.songReady)
    return { s with songReady := f + Liino.linkCD, abnormal := false
                    songEnergy := s.songEnergy + Liino.link_usp
                    refund := f + Liino.atb_return_duration
                    damage := s.damage + regular (context s false) (liinoAtk s) (pm Liino.link_display_atk_scale) }
  | .dolly =>
    guard (f < s.corrosion)
    let x ← spend s Ardelia.skillCost
    return { x with corrosion := 0, abnormal := s.music > f, fragile := f + Ardelia.skill_duration_vul
                    dream := f + Ardelia.wp_duration
                    damage := s.damage + regular (context s true) (sheepAtk s) (pm Ardelia.skill_atk_scale) }
  | .jue =>
    -- 智形态：战技施加自然附着，立即接连携。爆炸在囹圄结束结算。
    guard (Jue.intellect + Jue.wp_wisd ≥ Jue.will && f ≥ s.jueReady)
    let x ← spend s Jue.skillCost
    let y := { x with target := { x.target with nature := x.target.nature + 1 }
                      cage := f + Jue.link_duration, jueReady := f + Jue.linkCD
                      jueEnergy := s.jueEnergy + Jue.link_usp }
    return { y with damage := s.damage +
                      jueHit s Jue.skill_atk_scale_wisd false +
                      jueHit y Jue.link_atk_scale_touch true }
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
    jueHit atBoom Jue.link_atk_scale_boom (atBoom.jueReady - Jue.linkCD + Jue.wp_duration > s.cage)
    else 0
  { s with t := advance s.t dt, damage := s.damage + extra }

open Move

-- 预放只允许不需要敌方目标的战技。敌人出现时保留姿态，清除空场伤害。
structure Plan where
  preload : Option Move
  moves : List Move
  deriving Repr, BEq

-- 第 0 帧主控提弗洛斯接触光点。只有非主控梨诺可对空预唱。
def prepare (pre : Option Move) (margin : Nat) : Option Team := do
  let mut s : Team := {}
  if let some m := pre then
    guard (m == sing)
    s ← step s m
  let x := tick s margin
  return { x with damage := 0, t := { x.t with sp := 200 } }

structure Timing where
  margin : Nat := 90
  -- 第五发发射至连携输入的假设间隔。必须早于 FinishFloating。
  cancelAfter : Nat := 1
  sheepDelay : Nat := 0
  deriving Inhabited

open Actions.snapshot

-- 第一条允许衔接的分支，未指定输入类别与投射物飞行时间。
def duration (s : Team) (m : Move) (next : Option Move) (timing : Timing) : Nat :=
  match m with
  | .ground => [attack1,attack2,attack3,attack4,attack5][s.t.groundStage.val]!.chain
  | .riseShot => normal_skill_floating_start.chain
  | .fire =>
    if s.t.air == 1 && next == some reset then timing.cancelAfter
    else [floating_attack5,floating_attack4,floating_attack3,floating_attack2,
          floating_attack1][s.t.air.val - 1]!.chain
  | .reset => if airborne s.t then combo_skillfloating.chain else combo_skill.chain
  | .jue => Actions.Jue.normal_skill.chain + Actions.Jue.combo_skill.chain
  | .sing => Actions.Liino.normal_skill.chain
  | .songLink => Actions.Liino.combo_skill.chain
  | .sheep => Actions.Ardelia.combo_skill.chain + timing.sheepDelay
  | .dolly => Actions.Ardelia.normal_skill.chain

def play (s : Team) (moves : List Move) (timing : Timing) : Option Team := do
  match moves with
  | [] => return s
  | m :: tail =>
    let dt := duration s m tail.head? timing
    -- 射击用第一条发射事件，连携在按下时检测浮空，队友动作块在衔接点结算。
    let offset := match m with
      | .fire => if s.t.air == 1 then 0 else floating_attack1.launch.headD 1
      | .reset | .riseShot => 0
      | _ => dt
    let x ← step (tick s offset) m
    let y := tick { x with t := { x.t with sp := min 200 x.t.sp } } (dt - offset)
    play y tail timing

def run (p : Plan) (timing : Timing := {}) : Option Team := do
  let start ← prepare p.preload timing.margin
  let s ← play start p.moves timing
  guard (s.sheepEnergy > 0 && s.jueEnergy > 0 && s.songEnergy > 0 && s.t.comboCD > 0)
  return tick s (s.cage - s.t.frame)

def insertions (m : Move) (xs : List Move) :=
  (List.range (xs.length + 1)).map fun i => xs.take i ++ [m] ++ xs.drop i

def variants (xs extra : List Move) :=
  extra.foldl (fun acc m => acc.flatMap (insertions m)) [xs]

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

structure Best where
  count : Nat := 0
  value : Nat := 0
  frames : Nat := 1
  plan : Plan := ⟨none,[]⟩
  deriving Repr

def search (ps : List Plan) (timing : Timing := {}) (fromContact := false) :=
  ps.foldl (fun (acc : Best) p =>
    match run p timing with
    | none => acc
    | some s =>
      let v := score s
      let dt := if fromContact then s.t.frame else s.t.frame - timing.margin
      if v * acc.frames > acc.value * dt then ⟨acc.count+1,v,dt,p⟩
      else { acc with count := acc.count+1 }) {}

end Squad
