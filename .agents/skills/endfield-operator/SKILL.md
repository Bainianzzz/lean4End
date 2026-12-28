---
name: endfield-operator
description: 在 lean4End 中新增或校正《明日方舟：终末地》干员的 Lean 4 战斗模型，涵盖 AKEData 固定配置、动作帧、技能机制与单人验证。
---

# 终末地干员建模

从 AKEData 干员页或 `plugin=combact` 链接取 `chr_…` ID。用户指定项优先。仓库默认角色 90 级精四、技能 12、潜能 0、信赖 4、满天赋，首把推荐武器 90 级潜能 0，基质 4/4/3。按武器突破下限加基质等级计算词条等级。

## 生成数值与动作

新建 `Endfield/Operators/<Name>/`，将角色登记到 `scripts/team_data.py` 和 `scripts/action_data.py`。在仓库根目录依次运行这两个 Python 脚本。提弗洛斯的数值由 `scripts/snapshot.py` 单独生成。修改生成器后核对产物差异，避免手改生成文件。

- **数值**。复用 `snapshot.py` 锁定的 TableCfg 和中文本地化，按 `skillGroupMap` 取各段、各形态的 SkillPatch。对照 `data/<Name>.json` 中的技能说明、blackboard 和天赋修正补齐 `Data.lean` 所需字段。队友脚本只抽取部分技能，尤其要核对终结技。区分千分比与百万分比。
- **动作**。SkillData 独立于版本表，核对 `data/actions.json` 中的技能 ID 和 SHA-256，摘要变化时先查源数据差异。只取启用事件，按 30 帧/秒生成 `Actions.lean`。区分总时长、独占帧、可接招、发射、命中和冷却起算。投射物命中时间缺证据时显式传参。

## 实现并验证机制

在 `Model.lean` 写干员自身的施放条件和事件前后状态。按触发时点处理技力、终结技能量、专属资源、连携窗口、冷却与武器叠层。伤害复用 `Endfield/Core/Damage.lean`，保留主副能力的有理数精度。多形态参考 `Jue/`，共用判定与各形态效果分文件。队友触发和出怪前回满技力等场景规则放在 `Endfield/Teams/`。

区分表内事实、用户给定条件和待验证假设。例如猎矢上限不能推出开局满箭。参考 `Typhoeus/Opening.lean`，在 `checks/Operators/<Name>.lean` 验证代表动作序列和关键边界，如冷却结束前一帧与结束帧。可行性证明只覆盖给定初态与路径。

按需编译对应模块，运行 `lake env lean checks/Operators/<Name>.lean`。新增角色时更新 DEVELOPMENT.md 中的仓库导航和 README.md 中的干员覆盖范围，独立研究结论放在 `docs/operators/<Name>.md`。
