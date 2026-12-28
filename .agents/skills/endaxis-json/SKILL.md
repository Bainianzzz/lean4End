---
name: endaxis-json
description: 将已规划的终末地循环（如 docs/Rotation.md）转换为可导入 Endaxis 的排轴 JSON，或按既定循环修改项目 JSON。仅讨论配队、搜索最优循环或修改 Lean 模型时不使用。
---

# Endaxis 排轴 JSON

以用户指定的循环为准，未指定来源时使用 [Rotation.md](../../../docs/Rotation.md) 中的推荐路线。保留队伍、配置、动作顺序和相对时序，不重新优化循环。

按 [v4 格式](../../../docs/Endaxis.md) 将动作写入各干员轨道的 `skillCasts`，输出完整项目文件。[endaxis.json](../../../docs/endaxis.json) 仅作结构样例，另存结果。若有无法确认的技能标识或时序，明确指出缺口，避免用样例值代替。

检查 JSON 可解析、活动方案引用有效、各轨动作与原循环一致。仅在用户要求时操作网页。
