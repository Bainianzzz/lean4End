# lean4End · 终末地配队助手开发指南

## 跟着提弗洛斯自然队做一次配队研究

**研究问题**　如果第五发射出后要等到第 15 帧才能按下连携，原来的开场还能打完吗？如果不能，现有候选里哪条路线的开场 DPS 最高？

已有 [自然队研究记录](docs/teams/TyphoeusNature.md) 给出了默认打法。下面用仓库里的数据复现结果，再改变一个条件重新搜索。安装 [Lean 4 和 Lake](https://lean-lang.org/install/) 后，在仓库根目录执行命令即可。已有快照足够完成实验，无需运行 Python 脚本。

### 1. 给 AI 或自己写一份研究任务

把下面这段交给能读取仓库并运行命令的 AI 编程助手。自己操作时也可以用它核对实验条件。

> 研究提弗洛斯、诀、艾尔黛拉、梨诺的单目标开场。主控提弗洛斯，沿用自然队文档的配装，出怪前可预唱，等待 90 帧。不开终结技，每人至多一次战技，四人都要触发连携。以出怪后 DPS 排名。
>
> 先复现默认搜索，再只改第五发到连携的间隔，分别测试 14 帧和 15 帧。每次先检查原路线，再搜索同一批候选。给出可行路线数、最高 DPS 对应的操作顺序、期望伤害和耗时。说明原路线在哪一步失效，区分模型假设与实机证据。附上复现命令，保留原有默认值。

### 2. 复现默认结果

```sh
lake build Endfield.Teams.TyphoeusNature.Plans
lake env lean Endfield/Teams/TyphoeusNature/Search.lean
```

按 [Search.lean](Endfield/Teams/TyphoeusNature/Search.lean) 中四个 `#eval` 的顺序读输出。

1. **默认搜索**。13,743 条候选中，`count = 277` 条可行。`plan.preload` 是出怪前的动作，`moves` 是出怪后的顺序。`value` 是总期望伤害乘 1,000 后向下取整的值。按 30 FPS 换算，出怪后 DPS 为 `145047943 / 1000 × 30 / 379 ≈ 11481.37`。
2. **三条指定路线**。每行左右两项分别是默认时序和艾尔黛拉连携额外等待 15 帧的结果。`report` 依次返回伤害评分、出怪后帧数、剩余技力、提弗洛斯终结技能量和射击数。
3. **原路线的输入窗口**。`report fiveFour` 依次测试第 1、7、14、15 帧。第 14 帧返回 `some (145047943, 392, 23, 22, 9)`，第 15 帧返回 `none`，表示这条路线未通过校验。
4. **从接触光点开始计时**。最后一组结果包含出怪前等待，耗时为 469 帧。比较路线时要统一计时起点。

### 3. 改一个条件，重新搜索

原路线失效后，还要检查其他候选。下面的命令直接从标准输入运行 Lean，无需改源文件。把 `[14, 15]` 换成其他帧数即可继续试验。

```sh
lake env lean --stdin <<'LEAN'
import Endfield.Teams.TyphoeusNature.Plans
open Squad.TyphoeusNature

#eval [14, 15].map fun delay =>
  let best := search candidates { cancelAfter := delay }
  (delay, best.count, best.value, best.frames, best.plan)
LEAN
```

每项依次是输入间隔、可行路线数、伤害评分、出怪后帧数和最佳方案。两次结果都以梨诺预唱开始，以艾尔黛拉和梨诺连携收尾。观察中间的 `fire`（射击）、`reset`（提弗洛斯连携）和 `jue`（诀战技接连携）。

- **第 14 帧**仍有 277 条可行路线。最优方案起飞后射五发，接提弗洛斯连携、诀的战技和连携，再射四发。期望伤害 145,047.943，耗时 392 帧。
- **第 15 帧**剩下 276 条。最优方案改为第四发后立即接提弗洛斯连携，然后接诀，再射五发。期望伤害 146,244.917，耗时 413 帧。这里的连携发生在第四发后，`cancelAfter` 只影响第五发直接接连携的动作组合。

为什么差一帧就会换路线？模型将第五发后的第 15 帧视为浮空结束点。沿 [Cycle.lean](Endfield/Teams/TyphoeusNature/Cycle.lean) 的 `duration → play → run` 查看动作间隔、状态推进和收尾条件，再从 [Effects.lean](Endfield/Teams/TyphoeusNature/Effects.lean) 的 `.reset` 跟到[提弗洛斯模型](Endfield/Operators/Typhoeus/Model.lean)的 `combo`。第 15 帧时，浮空宽限时间 `grace` 已归零。连携仍能释放，但不会恢复空中射击次数，后续第一发射击因 `air = 0` 失败。

仅凭 `none` 无法定位失败原因，排查其他路线时可用 `prepare` 取得初态，逐步检查 `step` 前的状态。保留下一动作信息，截断动作列表会改变第五发的耗时。

### 4. 记录结论，换一支队伍

把操作顺序、初始条件、候选范围、评分口径和待实测的输入窗口写进 [配队文档](docs/teams/)。[Plans.lean](Endfield/Teams/TyphoeusNature/Plans.lean) 的 `candidates` 决定搜了哪些路线。默认的 `best_of_candidates` 和 `attained` 只证明默认时序下的上界及其可达性。上面的两次实验是重新计算的结果，实机能否在对应帧输入仍需验证。

换队时，先在下表查有哪些干员能复用。缺少的干员按[干员建模指南](.agents/skills/endfield-operator/SKILL.md)补齐。先用一条已知打法验证技能触发和资源变化，再按[新增配队](#新增配队)扩展候选。将关键边界写成 `#guard`，参考[队伍检查](checks/Teams/TyphoeusNature.lean)。需要可视化排轴时，把最终动作顺序和帧数按 [Endaxis JSON 格式](.agents/skills/endaxis-json/SKILL.md)整理成导入文件。

## 仓库导航

| 干员 | 战斗机制 | 固定数值 | 动作时间轴 |
|---|---|---|---|
| 提弗洛斯 | [Model](Endfield/Operators/Typhoeus/Model.lean) | [Data](Endfield/Operators/Typhoeus/Data.lean) | [Actions](Endfield/Operators/Typhoeus/Actions.lean) |
| 诀 | [判定](Endfield/Operators/Jue/Model.lean) · [智诀](Endfield/Operators/Jue/Wisdom.lean) · [意诀](Endfield/Operators/Jue/Will.lean) | [Data](Endfield/Operators/Jue/Data.lean) | [Actions](Endfield/Operators/Jue/Actions.lean) |
| 艾尔黛拉 | [Model](Endfield/Operators/Ardelia/Model.lean) | [Data](Endfield/Operators/Ardelia/Data.lean) | [Actions](Endfield/Operators/Ardelia/Actions.lean) |
| 梨诺 | [Model](Endfield/Operators/Liino/Model.lean) | [Data](Endfield/Operators/Liino/Data.lean) | [Actions](Endfield/Operators/Liino/Actions.lean) |

角色的 Model.lean 只描述自身规则，不依赖具体队伍。Data.lean 和 Actions.lean 由脚本生成。提弗洛斯的配置、九发证明和机制边界见[单人研究](docs/operators/Typhoeus.md)。

## 新增配队

1. 在 `Endfield/Teams/<Name>/` 使用独立命名空间。参考[提弗洛斯自然队](Endfield/Teams/TyphoeusNature/)，按需实现下表中的模块。
2. 复用 [Core](Endfield/Core/) 的伤害、时间轴和搜索函数。用 `RotationSearch.maximize` 比较候选时，非法路线返回 `none`，合法路线返回总伤害和耗时帧数。零帧路线会被排除。
3. 将配队验证放在 `checks/Teams/<Name>.lean`，把研究范围和最优路线写入 `docs/teams/<Name>.md`。

| 模块 | 配队需要定义的内容 |
|---|---|
| State | 参战角色、资源、目标状态和可选动作 |
| Effects | 技能如何改变队伍状态、触发队友和结算伤害 |
| Cycle | 动作时序、初始条件、循环成功条件 |
| Plans | 候选操作序列、评分口径 |
| Search | 代表路线、搜索输出和有限范围内的证明 |

## 伤害结算

唯一理论来源是 [666bj《终末地数据机制导论》主帖第 1、2 节](https://bbs.nga.cn/read.php?tid=46094556)。快照仅提供角色、武器和技能输入。见 [Damage.lean](Endfield/Core/Damage.lean) 和 [算例](checks/Core/Damage.lean)。

- `Damage.regular` 接受对应属性、倍率、技能类别和基础伤害提升值。`Damage.anomaly` 独立计算物理异常、法术异常和法术爆发。碎冰按法术等级成长。强制施加异常默认不结算初始伤害。
- `Context` 默认按干员 5% 暴击率、50% 额外暴伤求期望，目标防御 100、零抗、未失衡。传入本段适用的效果，比例 1 表示 100%，抗性用点数。有效防御输入限非负，原帖未给出负防御公式。非主控系数是受击方参数。特殊乘区传入最终乘数。
- `Typhoeus.resolve` 接收命中前的 State 和单目标 Hit，分别返回直伤、爆发、箭雨和合计。按需要传入技能类别、队伍攻击加成、固定攻击与额外强度。武器叠层从下一事件生效。
- 计算使用有理数，不模拟客户端飘字取整。事件时刻和效果覆盖由调用方指定。敌方燃烧用 `enemyBurnTick` 单独计算每秒伤害。

## 按需验证与更新数据

使用 lean-toolchain 指定的 Lean 4，无第三方库。按修改范围选择对应命令。

```sh
lake build Endfield.Teams.TyphoeusNature.Plans
lake env lean Endfield/Teams/TyphoeusNature/Search.lean
lake env lean checks/Core/Damage.lean
lake env lean checks/Core/Search.lean
lake env lean checks/Operators/Typhoeus.lean
lake env lean checks/Teams/TyphoeusNature.lean
```

如需更新 [数据快照](data/) 和各干员的 Lean 常量，在仓库根目录依次运行以下命令。前两条分别处理提弗洛斯和三位队友，最后一条读取四份快照生成动作时间轴。

```sh
python3 scripts/snapshot.py
python3 scripts/team_data.py
python3 scripts/action_data.py
```
