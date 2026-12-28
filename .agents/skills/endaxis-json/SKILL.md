---
name: endaxis-json
description: 编写或修改 Endaxis 排轴项目 JSON 时使用，涵盖 v4 项目结构、干员轨道、技能标识和动作帧定位。
---

# Endaxis 排轴 JSON 格式（v4）

[完整 JSON 样例](assets/endaxis.json) 已验证可导入，仅含一名无武器干员。

## 项目结构

| 路径 | 格式 |
|---|---|
| 根对象 | `kind: "EndaxisProject"`、`schemaVersion: 4`、`fps: 30`。其余元数据和 `definitionLibrary` 见样例 |
| `scenarios[]` | 每个方案有唯一字符串 `id` 和显示名 `name`。根字段 `activeScenarioId` 引用其中一个 `id` |
| `scenarios[].battle` | `prepFrames` 为战前帧数，`durationFrames` 为战斗帧数，`resourceRules` 为技力配置 |
| `scenarios[].tracks` | 固定四个槽位，每个槽位为一条干员轨道或 `null` |

轨道包含唯一字符串 `id`、干员配置 `operator`、武器 `weapon`、装备 `gears`、初始状态 `initialState` 和动作数组 `skillCasts`。

- `operator.operatorSlug` 是 Endaxis 干员标识，如 `typhoeus`。等级、潜能、信赖、技能等级和天赋字段见样例。
- `weapon` 为 `null` 或包含 `weaponSlug`（字符串）、`level`、`potential`（整数）、`tuned`（布尔值）、`traitLevels`（按武器词条顺序排列的整数数组）的对象。

## 动作对象

`skillCasts[]` 每项表示一次施放。多段普攻每段各占一项，同一段的多次命中共用一项。

```json
{
  "id": "a1",
  "source": {
    "kind": "operatorSkill",
    "skillGroupKey": "basicAttack",
    "skillKey": "chr_0034_typhoea_attack1"
  },
  "placement": { "startFrame": 0 }
}
```

`id` 在方案内唯一。同一技能重复施放时，`source` 可复用。两项技能标识来自该干员的 Endaxis 定义，`skillGroupKey` 对应 `skillGroups[].key`，`skillKey` 必须属于该组或其变体的 `skillIds`。

`placement` 有两种互斥写法。

- `{"startFrame": 150}` 表示绝对开始帧。开战为 0，每秒 30 帧，最早为 `-prepFrames`。所有轨道共用同一时间原点。若以出怪为 0，原循环中出怪前 90 帧的动作对应 `-90`。
- `{"afterCastId": "a1"}` 表示紧接同轨动作 `a1`。前驱必须存在，最多有一个直接后继，引用不能成环。
