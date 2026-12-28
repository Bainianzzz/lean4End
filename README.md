# 终末地 · Lean 4 战斗模型

各队打法、搜索范围与验证见[配队索引](docs/Rotation.md)。
生成可导入的排轴文件见 [Endaxis JSON 格式](.agents/skills/endaxis-json/references/Endaxis.md)。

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
3. 将配队验证放在 `checks/Teams/<Name>.lean`，把研究范围和最优路线写入 `docs/teams/<Name>.md`，在[配队索引](docs/Rotation.md)中登记。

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

## 运行

使用 lean-toolchain 指定的 Lean 4，无第三方库。仓库内已有生成数据，可离线检查。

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
