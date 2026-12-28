<p align="center">
  <img src="docs/assets/hero.png" alt="Lean4End · Lean 4 × Arknights: Endfield" width="100%">
</p>

<h1 align="center">lean4End · 终末地配队助手</h1>

<p align="center">郑重感谢终末地社区的每一位工具开发者和资料贡献者</p>

<p align="center"><strong>中文</strong> · <a href="README.en.md">English</a></p>

lean4End 是面向《明日方舟：终末地》的 AI 辅助配队与排轴分析工具。你可以和 AI 编程助手一起研究一支队伍的打法，找出连携触发条件、技力瓶颈和影响伤害的关键操作。

## 怎么用

用能读取仓库、修改代码和运行命令的 AI 编程助手打开项目，告诉它你想研究的配队、想尝试的打法、想优化的轴。例如：

> 请你给出一套 提弗洛斯 + 决 + 梨诺 + 艾尔黛拉 这套配队方案下，出伤效率最高的不包含终结技的技能轴。

AI 根据问题整理干员机制、补充队伍规则并生成候选操作序列。Lean 4 按帧检查每条路线能否完成，计算期望伤害，并在给定候选范围内验证最优结果。你还可以让 AI 把选定的路线整理成 [Endaxis 排轴文件](.agents/skills/endaxis-json/SKILL.md)。

[伤害、时间轴和搜索模块](Endfield/Core/)可跨队伍复用。分析新阵容时，AI 会先按[干员建模指南](.agents/skills/endfield-operator/SKILL.md)补齐缺少的干员机制，再按[开发指南](DEVELOPMENT.md#新增配队)定义队友互动和搜索范围。

## 局限

当前仅建模提弗洛斯、诀、艾尔黛拉和梨诺的战斗数据，完整配队示例仅为提弗洛斯自然队，项目仅供娱乐，不构成任何参考建议。

## 示例：提弗洛斯自然队

提弗洛斯、诀、艾尔黛拉、梨诺，单目标无终结技开场。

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

再次感谢终末地社区的每一位工具开发者和资料贡献者

| 来源或工具 | 用途 |
| --- | --- |
| [AKEData](https://www.akedata.wiki/?plugin=v3_character&id=chr_0034_typhoea) · [版本清单](https://data.akedata.wiki/manifest.json) | 干员、武器和技能配置表固定在 1.7.2 热更新 `12641590-7`。动作帧另从 [SkillData](https://www.akedata.wiki/?plugin=v3_skill&id=chr_0034_typhoea_attack1&level=12) 提取，保存在[时间轴快照](data/actions.json)中。 |
| [666bj《终末地数据机制导论》](https://bbs.nga.cn/read.php?tid=46094556) | [伤害公式](Endfield/Core/Damage.lean)依据 NGA 主帖第 1、2 节实现。 |
| [AKE 代码分析](https://t.me/s/shiroha_leaks_ake?before=266) | 为提弗洛斯开局持有 4 枚猎矢的假设提供参考。 |
| [Endaxis 排轴终端](https://www.end-axis.com/) | 可视化编排技能时间轴。仓库提供 [v4 导入格式与样例](.agents/skills/endaxis-json/SKILL.md)。 |

如需用 Python 3 和 curl 更新数据快照或检查伤害算例，见[开发指南](DEVELOPMENT.md)。
