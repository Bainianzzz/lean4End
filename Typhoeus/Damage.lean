import Typhoeus

/- 伤害公式唯一来源：666bj《终末地数据机制导论》§1–2
   https://bbs.nga.cn/read.php?tid=46094556
   比率用 Rat，1 表示 100%。抗性、强度、防御用点数。 -/
namespace Damage

def pct (n : Nat) : Rat := (n : Rat) / 100
def pm (n : Nat) : Rat := (n : Rat) / 1000

def attack (base main sub bonus flat : Rat) : Rat :=
  (base * (1 + bonus) + flat) * (1 + main / 200 + sub / 500)

inductive Crit where | normal | critical | expected
inductive Skill where | battle | ultimate | other

inductive Resistance where
  | enemy (points ignore : Rat)
  | operator (agilityOrIntellect : Rat)

def Resistance.factor : Resistance → Rat
  | .enemy r i => 1 - (r - i) / 100
  | .operator a => max (1/10) (1 / (1 + a / 1000))

-- 只传入对本段生效的效果。增伤、增幅、脆弱、易伤各自区内加算。
structure Context where
  crit : Crit := .expected
  chance : Rat := 1/20
  critBonus : Rat := 1/2
  bonuses : List Rat := []
  reductions : List Rat := []
  amps : List Rat := []
  weak : List Rat := []
  shelter : List Rat := []
  fragile : List Rat := []
  vulnerable : List Rat := []
  defense : Rat := 100
  trueDamage : Bool := false
  staggered : Bool := false
  staggerBonus : Rat := 0
  resistance : Resistance := .enemy 0 0
  offControlFactor : Rat := 1
  chain : Fin 5 := 0
  specialFactors : List Rat := []

def product (xs : List Rat) := xs.foldl (· * ·) 1
def mitigation (xs : List Rat) := product (xs.map (1 - ·))

def Context.common (c : Context) : Rat :=
  let crit := match c.crit with
    | .normal => 1
    | .critical => 1 + c.critBonus
    | .expected => 1 + min 1 (max 0 c.chance) * c.critBonus
  let defense := if c.trueDamage then 1 else 100 / (100 + max 0 c.defense)
  let bonus := c.bonuses.sum + if c.staggered then c.staggerBonus else 0
  crit * (1 + bonus) * mitigation c.reductions * (1 + c.amps.sum) *
    mitigation c.weak * (1 - c.shelter.foldl max 0) * (1 + c.fragile.sum) *
    (1 + c.vulnerable.sum) * defense * (if c.staggered then 13/10 else 1) *
    c.resistance.factor * product c.specialFactors

def chainBonus (skill : Skill) (n : Fin 5) : Rat :=
  if n == 0 then 0 else pct ((n.val + 1) * match skill with
    | .battle => 15 | .ultimate => 10 | .other => 0)

def regular (c : Context) (stat rate : Rat) (skill := Skill.other) (flat : Rat := 0) :=
  (stat * rate + flat) * c.common * c.offControlFactor * (1 + chainBonus skill c.chain)

inductive Rank where | one | two | three | four

def Rank.layers : Rank → Nat
  | .one => 1 | .two => 2 | .three => 3 | .four => 4

inductive Reaction where
  | burst | lift | knockdown
  | crush (r : Rank) | breach (r : Rank)
  | conduct (r : Rank) | corrode (r : Rank) | freeze (r : Rank)
  | burn (r : Rank) | burnTick (r : Rank) | shatter (r : Rank)

def Reaction.rate : Reaction → Rat
  | .burst => pct 160
  | .lift | .knockdown => pct 120
  | .crush r => pct (150 * (1 + r.layers))
  | .breach r => pct (50 * (1 + r.layers))
  | .burnTick r => pct (12 * (1 + r.layers))
  | .shatter r => pct (120 * (1 + r.layers))
  | .conduct r | .corrode r | .freeze r | .burn r => pct (80 * (1 + r.layers))

-- 碎冰虽造成物理伤害，按 §2.1 属法术异常。
def Reaction.levelFactor (a : Reaction) (level : Nat) : Rat :=
  let divisor : Rat := match a with
    | .lift | .knockdown | .crush _ | .breach _ => 392
    | _ => 196
  1 + ((level - 1 : Nat) : Rat) / divisor

def anomaly (c : Context) (atk : Rat) (a : Reaction) (level : Nat) (intensity : Rat)
    (rateFactor : Rat := 1) (flat : Rat := 0) :=
  (atk * a.rate * rateFactor + flat) * c.common * a.levelFactor level * (1 + intensity / 100)

def effectFactor (intensity : Rat) := 1 + 2 * intensity / (intensity + 300)

-- 导电、碎甲。原始效果也决定腐蚀减抗上限。
def exposure (r : Rank) (intensity : Rat) (extra : Rat := 1) :=
  pct (8 + 4 * r.layers) * effectFactor intensity * extra

-- 在状态有效时调用，刷新时保留已降低的点数。
def corrosion (r : Rank) (intensity : Rat) (seconds : Nat) (previous : Rat := 0) :=
  let cap := 100 * exposure r intensity
  min (max cap previous) (max previous (cap * 3/10) + cap * 7/100 * seconds)

def liftPoise (intensity : Rat) : Rat := 10 * (1 + intensity / 200)

-- §2.6 敌方燃烧，每秒一次，共八次，忽略防御。
def enemyBurnTick (maxHP intellect : Rat) : Rat :=
  maxHP / 50 * (Resistance.operator intellect).factor

end Damage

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
