import Endfield.Cycle
open Damage Typhoeus

-- §1 基础伤害、同区合并及不同区叠乘。
#guard Damage.attack 600 400 200 (1/2) 100 == 3400
#guard regular { crit := .normal } 1000 (6/5) .other 1250 == 1225
#guard regular {} 100 1 == 205/4
#guard regular { crit := .critical, trueDamage := true } 100 1 == 150
#guard regular { crit := .normal, reductions := [1/5,1/2], weak := [1/2],
                 shelter := [1/2,1/4] } 100 1 == 5
#guard regular { crit := .normal, fragile := [1/10,1/5], vulnerable := [1/5],
                 bonuses := [1/10], staggerBonus := 1/10, staggered := true,
                 amps := [1/4], resistance := .enemy 50 10 } 100 1 ==
  50 * (13/10) * (6/5) * (6/5) * (13/10) * (5/4) * (3/5)

def chained : Context := { chain := 4, offControlFactor := 1/2, crit := .normal }
#guard regular chained 100 1 .battle == 175/4
#guard regular chained 100 1 .ultimate == 75/2
#guard anomaly chained 100 .burst 1 0 == 80
#guard anomaly chained 100 (.freeze .four) 1 0 == 200
#guard anomaly chained 100 (.shatter .one) 90 0 == 120 * (285/196)
#guard anomaly chained 100 (.crush .four) 90 100 == 750 * (481/392)
#guard anomaly chained 100 (.burnTick .two) 1 0 == 18
#guard (exposure .one (514/10) (133/100) * 10000).floor == 2062
#guard corrosion .one 0 0 == 36/10
#guard corrosion .one 0 10 == 12
#guard corrosion .one 0 1 6 == 684/100
#guard liftPoise 100 == 15
#guard (enemyBurnTick 6605 527 + 1/2).floor == 87

def arrow := resolve { windTime := 1 }
  { directBP := 10400, burstPct := 130, rainPct := 75, fieldBonus := 10 } { crit := .normal }
#guard arrow.direct == panelAttack * (104/100) * (1256/1000) / 2
#guard arrow.rain == panelAttack * (75/100) * (1256/1000) / 2
#guard arrow.burst == panelAttack * (16/10) * (13/10) * (285/196) *
  (156/100) * (1256/1000) * (11/10) / 2
