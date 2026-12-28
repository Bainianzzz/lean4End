# lean4End 开发指南

**中文** · [English](DEVELOPMENT.en.md)

已有配队只想换个条件？参考[调整连携时间并重新搜索](docs/teams/TyphoeusNature.md#改变连携输入时间)。下面以[提弗洛斯自然队](Endfield/Teams/TyphoeusNature/)为例，说明如何研究新配队。

## 新增配队

1. **确定要比较什么。** 写清主控、配装、初始资源、允许的动作和结束条件。自然队研究的是四人都触发连携的单目标开场，按出怪后 DPS 排名。若从接触光点开始计时，分母要加上出怪前的等待时间。
2. **先跑通一条已知打法。** 在 `Endfield/Teams/<Name>/` 下使用独立命名空间。用 [State](Endfield/Teams/TyphoeusNature/State.lean) 表示队伍和动作，[Effects](Endfield/Teams/TyphoeusNature/Effects.lean) 处理队友触发与伤害，[Cycle](Endfield/Teams/TyphoeusNature/Cycle.lean) 推进时间并检查结束条件。用 `#guard` 验证关键动作前后的技力、触发资格和冷却，参考[队伍检查](checks/Teams/TyphoeusNature.lean)。
3. **再扩展候选。** 参考 [Plans](Endfield/Teams/TyphoeusNature/Plans.lean)，列出允许交换或插入的动作。调用 [RotationSearch.maximize](Endfield/Core/Search.lean) 时，非法路线返回 `none`，合法路线返回 `some (伤害评分, 耗时帧数)`。搜索按两者的比值排名，排除零帧路线。
4. **验证并记录结果。** 在 `checks/Teams/<Name>.lean` 覆盖关键边界，在 `docs/teams/<Name>.md` 写明操作顺序、搜索范围和待实测假设。若要证明最优，参考 [Search](Endfield/Teams/TyphoeusNature/Search.lean) 同时证明候选集的评分上界和某条路线能达到该上界。改动候选集、初态或时序后，原证明不能直接用于新条件。

## 仓库导航

先查 [Operators](Endfield/Operators/) 能否复用已有机制。缺少的干员按[干员建模指南](.agents/skills/endfield-operator/SKILL.md)补齐。干员自身规则写在 `Model.lean`，跨角色互动留在队伍目录。`Data.lean` 和 `Actions.lean` 由脚本生成。

## 伤害结算

复用 [Damage.lean](Endfield/Core/Damage.lean) 和[算例](checks/Core/Damage.lean)。默认目标防御 100、零抗、未失衡，干员按 5% 暴击率、50% 额外暴伤求期望。比例用 1 表示 100%，抗性用点数。调用方按命中时刻传入生效的增益与减益。计算使用有理数，不模拟客户端飘字取整。

## 按需验证与更新数据

按修改范围选择命令。修改被导入的模块后，先用 Lake 编译相应依赖。以自然队为例：

```sh
lake build Endfield.Teams.TyphoeusNature.Plans
lake env lean checks/Teams/TyphoeusNature.lean
lake env lean Endfield/Teams/TyphoeusNature/Search.lean
```

修改通用伤害或搜索逻辑时，分别运行 `lake env lean checks/Core/Damage.lean` 或 `lake env lean checks/Core/Search.lean`。

仓库已包含[数据快照](data/)。仅在需要重新生成数据时使用 Python 3 和 curl，先生成干员数值，再提取动作帧。

```sh
python3 scripts/snapshot.py
python3 scripts/team_data.py
python3 scripts/action_data.py
```

脚本会复用 `.lake/ake` 和 `.lake/actions` 中的缓存。配置表版本固定在 [snapshot.py](scripts/snapshot.py)，重跑脚本不会自动切换到新版本。动作数据的 SHA-256 变化时，先核对源文件差异。
