import Endfield.Operators.Typhoeus.Model

open Typhoeus Typhoeus.Data

example : level = 90 ∧ skillLevel = 12 ∧ potential = 0 ∧ trust = 4 ∧
    huntLevel = 3 ∧ shieldLevel = 2 ∧ panelAgility = 350 ∧ baseAttack = 817 := by decide

-- 四次带附着射击后连携，再用一枚猎矢攻击两个目标。
def opening : Option (Nat × Nat × Nat × Nat × Nat × List Nat) := do
  let (start, _) ← battle { sp := 100, arrows := 0 }
  let mut s := start
  let mut e : Target := { nature := 4 }
  for _ in [:4] do
    let (next, [(rest, _)]) ← shoot s [e] | none
    s := advance next 15
    e := rest
  let (ready, _) ← combo s
  let (after, [(_, a), (_, b)]) ← shoot ready [{ nature := 1, inside := true }, e] | none
  guard (ready.air == 5 && ready.arrows == 4 && ready.insight == 0 && ready.comboCD == 570)
  guard (a.fieldBonus == 10 && b.fieldBonus == 0 && after.wind == 3)
  return (after.arrows.val, after.insight.val, after.usp, a.directBP, spellBonusPermille after,
          [a.burstPct, b.burstPct])

#guard opening == some (3, 2, 70, 10400, 320, [130, 100])
#guard (battle { sp := 99 }).isNone
#guard (combo { insight := 8, comboCD := 1 }).isNone
#guard (shoot { air := 2 } [{}, {}, {}]).isNone

def rainTest : Option (List Nat) := do
  let (start, explosion) ← ultimate { usp := 200, arrows := 0 }
  guard (start.air == 5 && start.arrows == 2 && explosion.directBP == 30000)
  guard (start.ultCD == 600 && explosion.poise == 20)
  let mut s := start
  let mut hits := []
  for _ in [:5] do
    let (next, [(_, h)]) ← shoot s [{}] | none
    guard (h.heavy == (hits.length == 4))
    if h.heavy then
      guard (h.directBP == 10000 && h.poise == 20 && h.burstPct == 100 && h.rainPct == 200)
    hits := hits ++ [h.rainPct]
    s := advance next 12
  guard (s.air == 0 && s.arrows == 0 && s.insight == 7 && s.usp == 0)
  guard (shoot s [{}]).isNone
  return hits

#guard rainTest == some [75, 75, 75, 75, 200]
def brokenGuard := (struck (rise {})).2
#guard (struck (rise {})).1 == 30
#guard !(rise (advance brokenGuard 539)).shield
#guard (rise (advance brokenGuard 540)).shield

def first := burst { wind := 4, windTime := 450 } true
def second := burst (advance first 3) true
#guard (burst first true).wind == 3
#guard (advance second 447).wind == 0
#guard (advance second 897).stacks == [3]
#guard spellBonusPermille (advance second 900) == 256
#guard (fieldTick (advance { field := 180 } 180) true).isNone
#guard (normal { groundStage := 4 } false true false 0).map (·.2.poise) == some 17
#guard cultivationBonus true .mineral == 30
#guard cultivationBonus false .fungus == 0

example : weaponPotential = 0 ∧ [gemRank1, gemRank2, gemRank3] = [4,4,3] ∧
    [weaponSkillLevel1, weaponSkillLevel2, weaponSkillLevel3] = [7,7,4] ∧
    weaponAtkPct = 29 := by decide
#guard artsIntensity first == 56
#guard spellBonusPermille { stacks := [1,2,3,4] } == 512

-- 帧边界与回能：自然附着额外回能，连携回能，200 封顶。
#guard (burst (advance first 2) true).wind == 3
#guard second.wind == 2
#guard (advance { comboCD := combo_skill_cd } 569).comboCD == 1
#guard (advance { comboCD := combo_skill_cd } 570).comboCD == 0
#guard (advance { ultCD := ultimate_skillfloating_cd } 599).ultCD == 1
#guard (advance { ultCD := ultimate_skillfloating_cd } 600).ultCD == 0
#guard (shoot { air := 5 } [{ nature := 1 }]).map (·.1.usp) == some 12
#guard (combo { insight := 8, usp := 195 }).map (·.1.usp) == some 200
#guard (ultimate { usp := 199 }).isNone
def resting := rest { state := { arrows := 1 } } 89
#guard resting.state.arrows == 1
#guard (rest resting 1).state.arrows == 2
#guard (rest resting 900).state.arrows == 4

open Damage

def arrow := resolve { windTime := 1 }
  { directBP := 10400, burstPct := 130, rainPct := 75, fieldBonus := 10 } { crit := .normal }
#guard arrow.direct == panelAttack * (104/100) * (1256/1000) / 2
#guard arrow.rain == panelAttack * (75/100) * (1256/1000) / 2
#guard arrow.burst == panelAttack * (16/10) * (13/10) * (285/196) *
  (156/100) * (1256/1000) * (11/10) / 2
