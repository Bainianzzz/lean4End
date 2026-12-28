# lean4End · 明日方舟：终末地战斗模型

用 Lean 4 研究《明日方舟：终末地》的技能机制与配队排轴。模型按帧追踪技力、技能衔接和命中效果，筛出能完成的操作序列，再比较期望伤害与耗时。

## 提弗洛斯的第几发射击后接连携？

提弗洛斯的连携可以重置空中攻击次数。同样射九发，先射五发再接连携，和先射四发再接连携，哪种开场更好？

在提弗洛斯、诀、艾尔黛拉、梨诺组成的自然队中，限定单目标、不开终结技、四人都触发连携，模型从 13,743 条候选路线中筛出了 277 条可行路线。

| 射击顺序 | 期望总伤害 | 出怪后耗时（30 FPS） | 出怪后 DPS |
| --- | ---: | ---: | ---: |
| 5 + 4 | 145,048 | 379 帧 | 11,481 |
| 4 + 5 | 145,930 | 413 帧 | 10,600 |

**5 + 4 少打约 882 点伤害，但快了 34 帧，DPS 高出 8.31%。** [Lean 证明](Endfield/Teams/TyphoeusNature/Search.lean)表明，在当前候选集和默认时序下，5 + 4 的开场 DPS 最高。模型假设第五发射出后第 1 帧就能接连携，实机输入窗口仍需验证。这个结论也只适用于开场。

- [自然队排轴](docs/teams/TyphoeusNature.md)给出完整操作顺序、配装、衔接窗口和搜索范围。
- [提弗洛斯单人研究](docs/operators/Typhoeus.md)解释开局资源如何支持九发射击，以及每次命中如何结算。

## 数据来源与相关工具

| 来源或工具 | 用途 |
| --- | --- |
| [AKEData](https://www.akedata.wiki/?plugin=v3_character&id=chr_0034_typhoea) · [版本清单](https://data.akedata.wiki/manifest.json) | 干员、武器和技能配置表固定在 1.7.2 热更新 `12641590-7`。动作帧另从 [SkillData](https://www.akedata.wiki/?plugin=v3_skill&id=chr_0034_typhoea_attack1&level=12) 提取，保存在[时间轴快照](data/actions.json)中。 |
| [666bj《终末地数据机制导论》](https://bbs.nga.cn/read.php?tid=46094556) | [伤害公式](Endfield/Core/Damage.lean)依据 NGA 主帖第 1、2 节实现。 |
| [AKE 代码分析](https://t.me/s/shiroha_leaks_ake?before=266) | 为提弗洛斯开局持有 4 枚猎矢的假设提供参考。 |
| [Endaxis 排轴终端](https://www.end-axis.com/) | 可视化编排技能时间轴。仓库提供 [v4 导入格式与样例](.agents/skills/endaxis-json/SKILL.md)。 |

## 复现搜索

安装 [Lean 4 和 Lake](https://lean-lang.org/install/)，在仓库根目录运行以下命令。项目使用 [lean-toolchain](lean-toolchain) 指定的版本，已包含所需数据。

```sh
lake build Endfield.Teams.TyphoeusNature.Plans
lake env lean Endfield/Teams/TyphoeusNature/Search.lean
```

如需用 Python 3 和 curl 更新数据快照、添加配队或检查伤害算例，见[开发指南](DEVELOPMENT.md)。
