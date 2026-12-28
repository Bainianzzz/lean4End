# 终末地 · Lean 4 战斗模型

四人无终结技循环见 [打法、搜索范围与验证](docs/Rotation.md)。
生成可导入的排轴文件见 [Endaxis JSON 格式](docs/Endaxis.md)。

## 仓库导航

| 干员 | 战斗机制 | 固定数值 | 动作时间轴 |
|---|---|---|---|
| 提弗洛斯 | [Model](Endfield/Operators/Typhoeus/Model.lean) | [Data](Endfield/Operators/Typhoeus/Data.lean) | [Actions](Endfield/Operators/Typhoeus/Actions.lean) |
| 诀 | [判定](Endfield/Operators/Jue/Model.lean) · [智诀](Endfield/Operators/Jue/Wisdom.lean) · [意诀](Endfield/Operators/Jue/Will.lean) | [Data](Endfield/Operators/Jue/Data.lean) | [Actions](Endfield/Operators/Jue/Actions.lean) |
| 艾尔黛拉 | [Model](Endfield/Operators/Ardelia/Model.lean) | [Data](Endfield/Operators/Ardelia/Data.lean) | [Actions](Endfield/Operators/Ardelia/Actions.lean) |
| 梨诺 | [Model](Endfield/Operators/Liino/Model.lean) | [Data](Endfield/Operators/Liino/Data.lean) | [Actions](Endfield/Operators/Liino/Actions.lean) |

修改角色机制时编辑 Model.lean。Data.lean 和 Actions.lean 由脚本生成。共享伤害公式见 [Damage](Endfield/Damage.lean)，队伍状态见 [Team](Endfield/Team.lean)，排程与候选生成见 [Cycle](Endfield/Cycle.lean)，最优性验证见 [Search](Endfield/Search.lean)。

## 提弗洛斯单人配置

数据来自 [AKEData 干员页](https://www.akedata.wiki/?plugin=v3_character&id=chr_0034_typhoea) 和[版本清单](https://data.akedata.wiki/manifest.json)，锁定 1.7.2 热更新 12641590-7。以主控、无装备套装、无队友面板加成为默认场景。

| 固定项 | 取值 |
| --- | --- |
| 角色 | 90 级、精四、潜能 0、信赖 4、技能 12 |
| 属性 | 生命 5495、攻击 312、力量 97、敏捷 174、智识 99、意志 119 |
| 满天赋 | 游刃四节点合计敏捷 +60、猎物清点 3、猎手的专注 2 |
| 基建 | 晶石低语、孢子生灵均为 2 级，培养舱对应质料速度 +30% |
| 寒夜幽影 | 默认 90 级、潜能 0、适配基质（敏捷提升、攻击提升、迸发）Rank 4/4/3，叠加突破基础 3/3/1 后技能 7/7/4，攻击 505、敏捷 +116、攻击 +29%、法伤 +25.6% |

武器战技触发后源石技艺强度 +56，每层额外法伤 +6.4%，四层时武器共提供 +51.2% 法伤。Lean 中 spellBonusPermille 以千分比表示。

显示敏捷 350，角色和武器基础攻击之和 817。伤害计算保留快照中的主副能力小数和天赋节点，显示属性仍沿用整数。

## 伤害结算

唯一理论来源是 [666bj《终末地数据机制导论》主帖第 1、2 节](https://bbs.nga.cn/read.php?tid=46094556)。快照仅提供角色、武器和技能输入。见 [Damage.lean](Endfield/Damage.lean) 和 [算例](checks/DamageChecks.lean)。

- `Damage.regular` 接受对应属性、倍率、技能类别和基础伤害提升值。`Damage.anomaly` 独立计算物理异常、法术异常和法术爆发。碎冰按法术等级成长。强制施加异常默认不结算初始伤害。
- `Context` 默认按干员 5% 暴击率、50% 额外暴伤求期望，目标防御 100、零抗、未失衡。传入本段适用的效果，比例 1 表示 100%，抗性用点数。有效防御输入限非负，原帖未给出负防御公式。非主控系数是受击方参数。特殊乘区传入最终乘数。
- `Typhoeus.resolve` 接收命中前的 State 和单目标 Hit，分别返回直伤、爆发、箭雨和合计。按需要传入技能类别、队伍攻击加成、固定攻击与额外强度。武器叠层从下一事件生效。
- 计算使用有理数，不模拟客户端飘字取整。事件时刻和效果覆盖由调用方指定。敌方燃烧用 `enemyBurnTick` 单独计算每秒伤害。

## 运行

使用 lean-toolchain 指定的 Lean 4，无第三方库。仓库内已有生成数据，可离线检查。

```sh
lake build Endfield.Opening Endfield.Cycle
lake env lean Endfield/Search.lean
lake env lean checks/DamageChecks.lean
lake env lean checks/Scenarios.lean
lake env lean checks/Jue.lean
```

如需更新 [数据快照](data/) 和各干员的 Lean 常量，在仓库根目录依次运行以下命令。前两条分别处理提弗洛斯和三位队友，最后一条读取四份快照生成动作时间轴。

```sh
python3 scripts/snapshot.py
python3 scripts/team_data.py
python3 scripts/action_data.py
```

快照保留技能描述、原始浮点数和词条标记，Lean 按面板取整四维，倍率转成整数百分比。技能按 CharGrowthTable.skillGroupMap 关联，终结技仅引用 ultimate_skillfloating，故常规箭雨 75%、强化 200%。同前缀的 ultimate_skill 没有被该组引用。

## 首次进入副本的九发证明

[Opening.lean](Endfield/Opening.lean) 的 `nine_shots_eight_arrows` 通过 Lean 内核归约验证一条可行路径。首次进副本按 4 枚猎矢、4 点启示、100 技力、0 终结技能量、连携可用建模。初始猎矢来源为用户提供的开局条件和 [AKE 代码分析](https://t.me/s/shiroha_leaks_ake?before=266)，天赋原文只写了猎矢上限。连续脱战期间每 90 帧回 1 枚，保留不足 90 帧的余数。

目标没有自然附着，九发全部命中。强化射击强制触发自然爆发，猎物清点每次提供 1 点启示。表中数值为事件结算后状态。

| 示例帧 | 动作 | 剩余浮空次数 | 猎矢 | 启示 | 终结技能量 |
| --- | --- | --- | --- | --- | --- |
| 0 | 战技消耗 100 技力 | 5 | 4 | 4 | 0 |
| 27、45、63、81 | 第 1 至 4 发 | 4 → 1 | 3 → 0 | 5 → 8 | 0 |
| 108 | 浮空连携 | 5 | 4 | 0 | 10 |
| 166、184、202、220 | 第 5 至 8 发 | 4 → 1 | 3 → 0 | 1 → 4 | 10 |
| 247 | 第 9 发，免费强化重击 | 0 | 0 | 5 | 10 |

证明按射击前后的猎矢差值计数。第九发后不能直接再射，仍可以在结束浮空前接受连携。这里用第一条发射事件代替命中，按第一条可衔接分支排程。四人时序和假设见 [Rotation.md](docs/Rotation.md)。

## 时间与终结技能量

| 机制 | 帧数（30 FPS） | 终结技能量变化 |
| --- | ---: | --- |
| 连携冷却 | 570 | +10 |
| 箭阵持续 | 180 | 未另计 |
| 终结技冷却 | 600 | 消耗 200 |
| 空中普攻消耗自然附着 | 命中结算 | 额外 +12 |
| 护罩破碎冷却 | 540 | — |
| 身形如风持续 / 武器触发间隔 | 450 / 3 | — |
| 每层法伤加成持续 | 900 | — |

`State.frame` 是累计帧，`usp` 为终结技能量，按 200 封顶，与技力 `sp` 独立。仅累计配置明确的回能，未计入可能的通用回能。浮空连携在第 0 帧有 SetSkillCdAtOnce。重置、转化、首次命中及回能的实际偏移仍为 `none`。当前模型将这些效果合并为一次结算。

## 模型边界

- 提弗洛斯的 Model.lean 中动作返回 Option，none 代表当前条件不满足。advance 的单位是帧（30 FPS）。调用者提供时间、目标、附着、受击、离开浮空和箭阵命中事件。groundStage 从 0 开始，普通跳跃下落与技能浮空分开。处决回技力量由调用者给定。
- Hit.directBP 用万分比表示攻击倍率，10400 即 104%。自然爆发和箭雨先记录在 Hit 中，由 resolve 结算。武器计时独立，满四层时替换最早的一层。战技重放刷新身形如风。
- 双目标各消耗一层已有自然附着，按一次射击回一次启示和额外终结技能量。同一帧的自然爆发另计一次启示。后者依据猎物清点描述，前者的双目标回能次数仍需实测。
- 第五发免费强化，只有实际扣猎矢才享受 1.6 倍。终结技后五次空中普攻命中产生箭雨，前四次 75%，第五次 200% 且普攻为重击。假设落空占用一次机会。第五发后保留 15 帧衔接窗口，地面连携不升空，浮空连携只重置射击次数。护罩标记表示抗打断，未量化韧性。
- 目前按事件推演，按配置事件排程，未完整模拟动作分支、浮空超时、箭阵跳伤频率、自然附着生成或全队技力自然回复。技能表的隐藏参数保留在快照中，未确认触发方式的 loop/end 倍率不额外计伤。
- combo_iff、simultaneous 和 fifth_free 分别证明模型内的连携条件、同时爆发去重和第五发不扣箭。checks/Scenarios.lean 提供可执行的连携、箭雨、武器和护罩示例。
