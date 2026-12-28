import Endfield.Core.Damage
import Endfield.Operators.Typhoeus.Actions
import Endfield.Operators.Typhoeus.Data

namespace Typhoeus
open Data

def panelAgility := agility + trustAgi + weaponAgi
def baseAttack := attack + weaponAttack

inductive Material where | mineral | fungus | other

def cultivationBonus (stationed : Bool) (m : Material) : Nat :=
  if stationed then match m with
    | .mineral => mineralPct
    | .fungus => fungusPct
    | .other => 0
  else 0

-- 时间单位 帧（30 FPS）。第五发后仍有短暂浮空衔接窗口。能量与猎矢用有界类型。
def cap (n x : Nat) : Fin (n+1) := ⟨min n x, Nat.lt_succ_of_le (Nat.min_le_left ..)⟩

structure State where
  insight : Fin 9 := cap 8 initialInsight
  arrows : Fin 5 := 4 -- 首次进入副本
  frame : Nat := 0
  air : Fin 6 := 0
  grace : Nat := 0
  rain : Fin 6 := 0
  sp : Nat := 0
  usp : Nat := 0
  comboCD : Nat := 0
  ultCD : Nat := 0
  field : Nat := 0
  shield : Bool := false
  guardCD : Nat := 0
  wind : Nat := 0
  windTime : Nat := 0
  stacks : List Nat := []
  weaponCD : Nat := 0
  burstSeen : Bool := false
  groundStage : Fin 5 := 0
  deriving Repr

def airborne (s : State) : Bool := s.air > 0 || s.grace > 0

def advance (s : State) (dt : Nat) : State :=
  if dt == 0 then s else
  { s with frame := s.frame + dt, comboCD := s.comboCD - dt, ultCD := s.ultCD - dt
           grace := s.grace - dt, shield := s.shield && !(s.grace > 0 && dt ≥ s.grace)
           field := s.field - dt, guardCD := s.guardCD - dt
           windTime := s.windTime - dt, wind := if dt ≥ s.windTime then 0 else s.wind
           stacks := (s.stacks.map (· - dt)).filter (· > 0)
           weaponCD := s.weaponCD - dt, burstSeen := false }

def land (s : State) : State := { s with air := 0, grace := 0, shield := false }

-- 仅用于一整段连续脱战时间，保留余帧，重新入战时清零。
structure Rest where
  state : State
  remainder : Nat := 0

def rest (r : Rest) (dt : Nat) : Rest :=
  let elapsed := r.remainder + dt
  let t := advance (land r.state) dt
  ⟨{ t with arrows := cap 4 (t.arrows.val + elapsed / arrowRecoveryFrames) },
    elapsed % arrowRecoveryFrames⟩


def artsIntensity (s : State) := if s.windTime > 0 then phy_spell_up else 0
def spellBonusPermille (s : State) := spell_dmg_up_permille + s.stacks.length * spell_dmg_up2_permille

-- 传入同一时刻的自然爆发。队友触发也计入猎物清点，只有自身触发武器。
def burst (s : State) (own : Bool) : State :=
  let t := { s with burstSeen := true
                    insight := cap 8 (s.insight.val + if s.burstSeen then 0 else 1) }
  if own && s.weaponCD == 0 && s.wind > 0 && s.windTime > 0 then
    { t with wind := s.wind - 1, weaponCD := weaponInterval
             stacks := (spell_dmg_duration :: s.stacks).take spell_dmg_max_stack }
  else t


def rise (s : State) : State :=
  { s with air := 5, grace := 0, shield := s.guardCD == 0, groundStage := 0 }

-- 受到伤害，返回百分比减伤和受击后状态。抗打断仅由护罩标记表示。
def struck (s : State) : Nat × State :=
  if s.shield then (shieldPct, { s with shield := false, guardCD := shieldCD })
  else (0, s)

-- 每个命中目标的系数。直伤使用基点，爆发与箭雨使用百分比，0 表示未触发。
structure Hit where
  directBP : Nat
  heavy : Bool := false
  poise : Nat := 0
  burstPct : Nat := 0
  rainPct : Nat := 0
  fieldBonus : Nat := 0
  slow : Nat := 0
  deriving Repr

def hit (pct : Nat) (poise : Nat := 0) : Hit := { directBP := pct * 100, poise }

abbrev Result := Option (State × Hit)

def battle (s : State) : Result := do
  guard (s.sp ≥ normal_skill_floating_start_cost && !airborne s)
  return ({ rise s with sp := s.sp - normal_skill_floating_start_cost
                        wind := wind_grant, windTime := wind_duration },
          hit normal_skill_floating_start_atk_scale)

-- 相对按键的帧偏移。未观测的时点保持 none，不能当作 0 帧延迟。
structure ComboTiming where
  cooldownStart : Option Nat := none
  resetAir : Option Nat := none
  convertArrows : Option Nat := none
  firstHit : Option Nat := none
  energyGain : Option Nat := none
  deriving Repr

def measuredComboTiming : ComboTiming := { cooldownStart := some Actions.Typhoeus.cdStart }

-- 当前为单次结算。未建模输入至结算期间的动作。
def combo (s : State) : Result := do
  guard (s.insight == 8 && s.comboCD == 0)
  return ({ s with insight := 0, arrows := cap 4 (s.arrows.val + s.insight.val / 2)
                   air := if airborne s then 5 else 0
                   grace := 0
                   field := combo_skill_persistent_time, comboCD := combo_skill_cd
                   usp := min ultimate_skillfloating_cost (s.usp + combo_skill_usp) },
          hit combo_skill_atk_scale combo_skill_poise)

-- 外部提供箭阵命中时刻，不从持续时间猜测跳伤间隔。
def fieldTick (s : State) (inside : Bool) : Option Hit :=
  if inside && s.field > 0 then
    some { hit combo_skill_atk_scale_persistent with slow := combo_skill_persistent_slow }
  else none

def ultimate (s : State) : Result := do
  guard (s.usp ≥ ultimate_skillfloating_cost && s.ultCD == 0)
  return ({ rise s with rain := 5, usp := s.usp - ultimate_skillfloating_cost
                        ultCD := ultimate_skillfloating_cd
                        arrows := cap 4 (s.arrows.val + ultimate_skillfloating_arrow_num_given) },
          hit ultimate_skillfloating_atk_scale_main ultimate_skillfloating_poise)

structure Target where
  nature : Nat := 0
  inside : Bool := false
  deriving Repr

-- 一次齐射最多两个目标。返回每个目标剩余附着及命中结果。
def shoot (s : State) (targets : List Target) : Option (State × List (Target × Hit)) := do
  guard (s.air > 0 && targets.length ≤ 2)
  let fifth := s.air == 1
  let paid := !fifth && s.arrows > 0
  let enhanced := paid || fifth
  let used := targets.any (·.nature > 0)
  let landed := !targets.isEmpty
  let base := if fifth then floating_attack5_atk_scale_base else floating_attack1_atk_scale_base
  let rain := if s.rain == 0 then 0 else if s.rain == 1 then
                ultimate_skillfloating_atk_scale_center else ultimate_skillfloating_atk_scale_outer
  let t := { s with air := cap 5 (s.air.val - 1)
                    arrows := cap 4 (s.arrows.val - paid.toNat)
                    insight := cap 8 (s.insight.val + used.toNat)
                    rain := cap 5 (s.rain.val - 1)
                    usp := min ultimate_skillfloating_cost (s.usp + used.toNat * floating_attack1_usp_recover)
                    sp := s.sp + if fifth && landed then floating_attack5_atb else 0 }
  let t := if enhanced && landed then burst t true else t
  return (if fifth then { t with grace := Actions.Typhoeus.finishFloating } else t, targets.map fun e =>
    ({ e with nature := e.nature - 1 },
     { directBP := base * (if paid then paidPct else 100)
       heavy := fifth
       poise := if fifth then floating_attack5_poise else 0
       rainPct := rain
       burstPct := if !enhanced then 0 else if e.nature > 0 then
                     floating_attack1_enchence_burst_damage_rate else 100
       fieldBonus := if enhanced && e.inside && s.field > 0 then
                       combo_skill_persistent_naturalburst_increase else 0 }))

def normal (s : State) (staggered nearby jumping : Bool) (executionSP : Nat) : Result := do
  guard (!airborne s)
  if nearby && staggered then
    return ({ s with sp := s.sp + executionSP, groundStage := 0 }, hit power_attack_atk_scale)
  if jumping then
    return ({ s with groundStage := 0 }, hit plunging_attack_end_atk_scale)
  let pct := #[attack1_atk_scale, attack2_atk_scale, attack3_atk_scale,
               attack4_atk_scale, attack5_atk_scale][s.groundStage.val]'s.groundStage.isLt
  let heavy := s.groundStage == 4
  return ({ s with groundStage := if heavy then 0 else s.groundStage + 1
                   sp := s.sp + if heavy then attack5_atb else 0 },
          { hit pct (if heavy then attack5_poise else 0) with heavy })

end Typhoeus

namespace Typhoeus
open Data

theorem combo_iff (s : State) :
    (combo s).isSome = true ↔ s.insight = 8 ∧ s.comboCD = 0 := by
  by_cases h : s.insight = 8 <;> by_cases c : s.comboCD = 0 <;>
    simp [combo, h, c, guard]

theorem simultaneous (s : State) (a b : Bool) :
    (burst (burst s a) b).insight = (burst s a).insight := by
  have idem (x : Fin 9) : cap 8 x.val = x := by
    apply Fin.ext
    exact Nat.min_eq_right (Nat.le_of_lt_succ x.isLt)
  unfold burst
  split <;> simp [idem] <;> split <;> simp [idem] <;> split <;> rfl

theorem fifth_free (s : State) (h : s.air = 1) (e : Target) :
    (shoot s [e]).map (fun r => r.1.arrows) = some s.arrows := by
  have idem : cap 4 s.arrows.val = s.arrows := by
    apply Fin.ext
    exact Nat.min_eq_right (Nat.le_of_lt_succ s.arrows.isLt)
  simp [shoot, h, guard, burst, idem]
  <;> split <;> rfl

end Typhoeus

namespace Typhoeus
open Damage

def panelAttack (bonus flat : Rat := 0) :=
  Damage.attack baseAttack (Data.mainStat + Data.weaponAgi) Data.subStat (pct Data.weaponAtkPct + bonus) flat

structure Breakdown where
  direct : Rat
  burst : Rat
  rain : Rat
  deriving Repr

def Breakdown.total (d : Breakdown) := d.direct + d.burst + d.rain

-- 传入命中前状态。箭雨单独结算，不继承本次普攻的连击或箭阵爆发加成。
def resolve (s : State) (h : Hit) (c : Context := {}) (skill := Skill.other)
    (atkBonus flatAtk extraIntensity : Rat := 0) : Breakdown :=
  let atk := panelAttack atkBonus flatAtk
  let ctx := { c with bonuses := pm (spellBonusPermille s) :: c.bonuses }
  let b := { ctx with vulnerable := pct h.fieldBonus :: ctx.vulnerable }
  { direct := regular ctx atk ((h.directBP : Rat) / 10000) skill
    burst := if h.burstPct == 0 then 0 else
      anomaly b atk .burst Data.level (artsIntensity s + extraIntensity) (pct h.burstPct)
    rain := regular ctx atk (pct h.rainPct) }

end Typhoeus
