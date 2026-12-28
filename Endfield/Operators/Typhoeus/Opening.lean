import Endfield.Operators.Typhoeus.Model

namespace Typhoeus.Opening

-- 这是结算事件的示例排程，不代表实测动画帧。动作间隔可替换。
inductive Action where | battle | shot | combo
  deriving Repr, DecidableEq

structure Row where
  frame : Nat
  action : Action
  spent : Nat
  arrows : Nat
  insight : Nat
  remaining : Nat
  usp : Nat
  heavy : Bool
  deriving Repr, DecidableEq

def step (s : State) (a : Action) : Result := do
  match a with
  | .battle => battle s
  | .combo => combo s
  | .shot =>
    let (next, [(_, h)]) ← shoot s [{}] | none
    guard (h.burstPct > 0)
    return (next, h)

def run (s : State) (events : List (Nat × Action)) : Option (State × List Row) := do
  match events with
  | [] => return (s, [])
  | (frame, a) :: tail =>
    guard (frame ≥ s.frame)
    let before := advance s (frame - s.frame)
    let (next, h) ← step before a
    let row : Row := ⟨next.frame, a, before.arrows.val - next.arrows.val,
      next.arrows.val, next.insight.val, next.air.val, next.usp, h.heavy⟩
    let (last, rows) ← run next tail
    return (last, row :: rows)

open Actions.Typhoeus

def plan : List (Nat × Action) :=
  let a := normal_skill_floating_start.chain
  let b := a + floating_attack1.chain
  let c := b + floating_attack2.chain
  let d := c + floating_attack3.chain
  let reset := d + floating_attack4.chain
  let shift := reset + combo_skillfloating.chain - a
  let first : List (Nat × Action) :=
    [(a + floating_attack1.launch.headD 1,.shot), (b + floating_attack2.launch.headD 1,.shot),
     (c + floating_attack3.launch.headD 1,.shot), (d + floating_attack4.launch.headD 1,.shot)]
  [(0,.battle)] ++ first ++ [(reset,.combo)] ++
    first.map (fun (f,m) => (f+shift,m)) ++ [(reset+shift,.shot)]

def opening := run { sp := 100 } plan

def summary := opening.map fun (last, rows) =>
  let shots : List Row := rows.filter (fun (r : Row) => r.action == Action.shot)
  (shots.length, (shots.map Row.spent).sum, shots.map Row.spent,
   shots.map Row.insight, shots.map Row.usp, shots.map Row.heavy,
   last.arrows.val, last.air.val, last.comboCD, (shoot last [{}]).isNone)

-- some 要求所有动作合法且每次命中均触发自然爆发。逐发统计实际扣箭。
theorem nine_shots_eight_arrows :
    summary = some (9, 8, [1,1,1,1,1,1,1,1,0],
      [5,6,7,8,1,2,3,4,5], [0,0,0,0,10,10,10,10,10],
      [false,false,false,false,false,false,false,false,true],
      0, 0, 431, true) := by rfl

end Typhoeus.Opening
