import Endfield.Team
import Endfield.Operators.Liino.Model
import Endfield.Operators.Ardelia.Model
import Endfield.Operators.Jue.Model

namespace Squad
open Typhoeus Damage

def tyHit (s : Team) (r : Result) : Option Team := do
  let (t,h) ← r
  return { s with t, heavy := s.heavy || (h.heavy && !s.broken && s.target.nature == 0)
                  damage := s.damage + (resolve s.t h (context s true) .other (musicBonus s)).total }

def step (s : Team) (m : Move) : Option Team := do
  let f := s.t.frame
  match m with
  | .sing => Liino.sing s
  | .ground => tyHit s (normal s.t false true false 0)
  | .sheep => Ardelia.link s
  | .songLink => Liino.songLink s
  | .dolly => Ardelia.cast s
  | .jue => Jue.castAndLink s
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

open Actions.Typhoeus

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
