import Endfield.Teams.TyphoeusNature.Effects

namespace Squad.TyphoeusNature
open Typhoeus Move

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

end Squad.TyphoeusNature
