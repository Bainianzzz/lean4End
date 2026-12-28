# lean4End · 终末地配队助手

lean4End 是面向《明日方舟：终末地》的 AI 辅助配队与排轴分析工具。你可以和 AI 编程助手一起研究一支队伍的打法，找出连携触发条件、技力瓶颈和影响伤害的关键操作。

## 怎么用

用能读取仓库、修改代码和运行命令的 AI 编程助手打开项目，告诉它你的队伍、战斗条件和想比较的打法。例如：

> 我想让这支队伍在不开终结技的情况下打出四人连携。请比较不同的技能顺序，列出每一步的剩余技力、总伤害和耗时。如果某个顺序打不出来，指出卡在哪一步。

AI 根据问题整理干员机制、补充队伍规则并生成候选操作序列。Lean 4 按帧检查每条路线能否完成，计算期望伤害，并在给定候选范围内验证最优结果。你还可以让 AI 把选定的路线整理成 [Endaxis 排轴文件](.agents/skills/endaxis-json/SKILL.md)。

[伤害、时间轴和搜索模块](Endfield/Core/)可跨队伍复用。当前已建模提弗洛斯、诀、艾尔黛拉和梨诺，完整配队示例为提弗洛斯自然队。分析新阵容时，先按[干员建模指南](.agents/skills/endfield-operator/SKILL.md)补齐缺少的干员机制，再按[开发指南](DEVELOPMENT.md#新增配队)定义队友互动和搜索范围。

## 示例：提弗洛斯自然队

**无终结技开场推荐 5+4。** 出怪后 DPS 比 4+5 高 **8.31%**。

| 路线 | 期望总伤害 | 出怪后耗时 | 出怪后 DPS |
| --- | ---: | ---: | ---: |
| **5+4** | 145,047.943 | 379 帧 | **11,481.37** |
| 4+5 | 145,929.647 | 413 帧 | 10,600.22 |

[查看完整打法和实机限制](docs/teams/TyphoeusNature.md) · [单人机制分析](docs/operators/Typhoeus.md) · [Lean 证明](Endfield/Teams/TyphoeusNature/Search.lean)

<details>
<summary>复现这支队伍的搜索结果</summary>

安装 [Lean 4 和 Lake](https://lean-lang.org/install/)，在仓库根目录运行以下命令。项目使用 [lean-toolchain](lean-toolchain) 指定的版本，已包含所需数据。

```sh
lake build Endfield.Teams.TyphoeusNature.Plans
lake env lean Endfield/Teams/TyphoeusNature/Search.lean
```

</details>

## 数据来源与相关工具

| 来源或工具 | 用途 |
| --- | --- |
| [AKEData](https://www.akedata.wiki/?plugin=v3_character&id=chr_0034_typhoea) · [版本清单](https://data.akedata.wiki/manifest.json) | 干员、武器和技能配置表固定在 1.7.2 热更新 `12641590-7`。动作帧另从 [SkillData](https://www.akedata.wiki/?plugin=v3_skill&id=chr_0034_typhoea_attack1&level=12) 提取，保存在[时间轴快照](data/actions.json)中。 |
| [666bj《终末地数据机制导论》](https://bbs.nga.cn/read.php?tid=46094556) | [伤害公式](Endfield/Core/Damage.lean)依据 NGA 主帖第 1、2 节实现。 |
| [AKE 代码分析](https://t.me/s/shiroha_leaks_ake?before=266) | 为提弗洛斯开局持有 4 枚猎矢的假设提供参考。 |
| [Endaxis 排轴终端](https://www.end-axis.com/) | 可视化编排技能时间轴。仓库提供 [v4 导入格式与样例](.agents/skills/endaxis-json/SKILL.md)。 |

如需用 Python 3 和 curl 更新数据快照或检查伤害算例，见[开发指南](DEVELOPMENT.md)。
