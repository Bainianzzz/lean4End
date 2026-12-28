# 直接生成 Endaxis 排轴 JSON

从 [endaxis.json](endaxis.json) 复制完整项目，在本地写入动作，最后一次性导入[排轴终端](https://www.end-axis.com/timeline)。样例已在在线版验证，提弗洛斯从第 0 帧开始完整普攻，第 150 帧释放战技。六个动作都有伤害。样例没有武器和装备，仅用于验证格式。

## 生成新文件

在仓库根目录运行下面的命令。它从样例提取技能标识，重新生成两轮动作，第二轮从第 10 秒开始。按目标排程替换循环即可。

```sh
python3 - <<'PY'
import json
from pathlib import Path

project = json.loads(Path("docs/endaxis.json").read_text())
scenario = project["scenarios"][0]
scenario["name"] = "提弗洛斯两轮"
track = scenario["tracks"][0]
sources = {c["id"]: c["source"] for c in track["skillCasts"]}
casts = []
for start in (0, 300):
    for key in ("a1", "a2", "a3", "a4", "a5", "e"):
        if key in ("a1", "e"):
            placement = {"startFrame": start + (150 if key == "e" else 0)}
        else:
            placement = {"afterCastId": casts[-1]["id"]}
        casts.append({"id": f"ty-{start}-{key}", "source": sources[key],
                      "placement": placement})
track["skillCasts"] = casts
Path("rotation.json").write_text(json.dumps(project, ensure_ascii=False, indent=2) + "\n")
PY
```

## 换排程或干员

- 保留外层 `EndaxisProject`、`schemaVersion: 4` 和四个轨道槽位。空槽填 `null`。多方案时让 `activeScenarioId` 指向目标方案的 `id`。
- 每次施放给一个方案内唯一的 `id`。同一技能可复用 `source`。完整普攻逐段写入，提弗洛斯的第五段就是重击。
- 已知绝对帧时写 `placement.startFrame`。每秒 30 帧，开战为 0，战前最早为 `-battle.prepFrames`。已有帧数直接用，先确认来源帧率。样例的 150 帧是开战后 5 秒。
- 紧接上一段时只写 `placement.afterCastId`，引用同轨前一个动作的实例 ID。两种定位互斥，每个前驱最多接一个后继，引用不能成环。跨轨对齐用绝对帧。
- 换人时同时更新轨道 ID、`operator.operatorSlug`、养成配置和技能来源。内置技能用 `source.kind = "operatorSkill"`。从同版本项目或站点公开的干员定义中查 `skillGroups`，取组的 `key` 作 `skillGroupKey`，取该组或变体的 `skillIds` 成员作 `skillKey`。例如提弗洛斯的 slug 是 `typhoeus`，战技组为 `battleSkill`，技能却叫 `chr_0034_typhoea_normal_skill_floating_start`。无法从 slug 直接拼出技能名。
- 查新技能时，从时间轴页面 HTML 找当前入口 JS，在入口里搜索 `typhoeus.generated` 等干员模块名，按实际资源路径读取对应文件，搜索 `skillGroups:`。文件名里的哈希随版本变化。

## 验收

在「文件 → 导入文件」选择 JSON，用「导入部分方案 → 导入所选方案」追加。核对新方案名、轨道、动作数和开始帧。上面的两轮应有 12 个动作，战技分别在第 150、450 帧。若只看到干员，先检查目标轨道的 `skillCasts` 是否为空。再看战斗日志中的技力、连携条件和伤害。导入成功只说明格式被接受。
