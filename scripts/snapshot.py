"""Recreate the fixed combat slice from the pinned AKEData tables."""
import json
import subprocess
import sys
from pathlib import Path

cache = Path(sys.argv[1] if len(sys.argv) > 1 else ".lake/ake")
cache.mkdir(parents=True, exist_ok=True)
url = "https://data.akedata.wiki/public/1.7.2/12641590-7/TableCfg/"

def table(name):
    path = cache / name
    if not path.exists():
        raw = subprocess.check_output(["curl", "-fsSL", "--max-time", "180", "--retry", "2", url + name + ".json"])
        json.loads(raw)
        path.write_bytes(raw)
    return json.loads(path.read_bytes())

texts = table("I18nTextTable_CN")
def localize(x):
    if isinstance(x, list):
        return list(map(localize, x))
    if isinstance(x, dict):
        if "text" in x and "id" in x:
            return texts.get(str(x["id"]), x["text"])
        return {key: localize(v) for key, v in x.items()}
    return x

def extract(cid):
    char = table("CharacterTable")[cid]
    growth = table("CharGrowthTable")[cid]
    recommend = table("CharWpnRecommendTable")[cid]
    wid = recommend["weaponIds1"][0]
    weapon = table("WeaponBasicTable")[wid]
    name = localize(table("ItemTable")[wid]["name"])

    stats, = [row for row in char["attributes"] if row["breakStage"] == 4
              and row["Attribute"]["attrs"][0]["attrValue"] == 90]
    nodes = growth["talentNodeMap"]
    agi = [nodes[cid+"_"+i]["attributeNodeInfo"] for i in "1357"]
    effects = table("PotentialTalentEffectTable")
    talents = {}
    def highest(rows, index):
        return max((r for r in rows if r.get("index", 0) == index and r.get("level")),
                   key=lambda r: r["level"])

    passives = [highest([v["passiveSkillNodeInfo"] for v in nodes.values()], i) for i in range(2)]
    ship = table("SpaceshipSkillTable")
    factory = [dict(ship[r["skillId"]], index=r.get("skillIndex", 0))
               for r in table("SpaceshipCharSkillTable")[cid]["skillList"]]
    factory = [highest(factory, i) for i in range(2)]
    for node in passives:
        talents[localize(node["name"])] = effects[node["talentEffectId"]]
    patch = table("SkillPatchTable")
    def skill(key, level):
        row, = [r for r in patch[key]["SkillPatchDataBundle"] if r["level"] == level]
        return row

    groups = growth["skillGroupMap"]
    skills = {i: skill(i, 12) for group in groups.values() for i in group["skillIdList"]}
    if cid.endswith("typhoea"): assert {i for i in patch if i.startswith(cid+"_")} - set(skills) == {cid+"_ultimate_skill"}
    bounds = table("WeaponBreakThroughTemplateTable")[weapon["breakthroughTemplateId"]]["list"][-1]
    gemRanks = [4, 4, 3]
    gemTags = [skill(i, 1)["tagId"] for i in weapon["weaponSkillList"]]
    assert wid in table("GemTagKeyToWeaponTable")["+".join(gemTags)]["list"]
    gemTable = table("GemTable")
    gemNames = [next(localize(v["tagName"]) for v in gemTable.values() if v["tagId"] == tag)
                for tag in gemTags]
    weaponSkills = []
    for i, b, rank in zip(weapon["weaponSkillList"], bounds["skillLevelBounds"], gemRanks, strict=True):
        level = b["lowerBound"] + rank
        assert level <= b["upperBound"]
        weaponSkills.append(skill(i, level))
    upgrade = table("WeaponUpgradeTemplateTable")[weapon["levelTemplateId"]]["list"][-1]
    snapshot = dict(source=url, charId=cid, name=growth["name"], stats=stats,
                    main=char["mainAttrType"], secondary=char["subAttrType"], potential=0,
                    trust=4, attributeNodes=agi, talents=talents, passiveNodes=passives, factory=factory, groups=groups, skills=skills,
                    recommended=recommend, weaponId=wid, weaponName=name, weaponStats=upgrade,
                    weaponSkills=weaponSkills, weaponPotential=0, gemRanks=gemRanks,
                    gemTags=gemTags, gemNames=gemNames)
    return snapshot

def damage_stats(d):
    from fractions import Fraction
    char = table("CharacterTable")[d["charId"]]
    attrs = {a["attrType"]: Fraction(str(a["attrValue"])) for a in d["stats"]["Attribute"]["attrs"]}
    for node in d["attributeNodes"]:
        for a in node["attributeModifiers"]:
            attrs[a["attrType"]] += Fraction(str(a["attrValue"]))
    for key, name in [("mainAttrType", "mainStat"), ("subAttrType", "subStat")]:
        value = attrs[char[key]]
        yield f"def {name} : Rat := {value.numerator} / {value.denominator}"

if __name__ == "__main__":
    snapshot = extract("chr_0034_typhoea")
    cid, wid, name = snapshot["charId"], snapshot["weaponId"], snapshot["weaponName"]
    stats, skills, talents = snapshot["stats"], snapshot["skills"], snapshot["talents"]
    passives, factory, agi = snapshot["passiveNodes"], snapshot["factory"], snapshot["attributeNodes"]
    upgrade, gemRanks, weaponSkills = snapshot["weaponStats"], snapshot["gemRanks"], snapshot["weaponSkills"]
    assert (wid, name) == ("wpn_funnel_0019", "寒夜幽影")
    Path("data/Typhoeus.json").write_text(json.dumps(localize(snapshot), ensure_ascii=False, indent=2)+"\n")

    # Display-scale percentages; raw floats stay in the snapshot.
    lines = ["-- Generated by snapshot.py. Durations in frames at 30 FPS.",
             "namespace Typhoeus.Data"]
    def emit(key, value):
        lines.append(f"def {key} : Nat := {round(value)}")

    def bb(row):
        return {a["key"]: a["value"] for a in row["blackboard"]}

    for key, value in dict(charId=cid, charName=localize(snapshot["name"]), weaponId=wid, weaponName=name).items():
        lines.append(f'def {key} : String := "{value}"')
    for key, value in dict(trust=snapshot["trust"], potential=snapshot["potential"],
                           weaponLevel=upgrade["weaponLv"], skillLevel=next(iter(skills.values()))["level"],
                           huntLevel=passives[0]["level"], shieldLevel=passives[1]["level"]).items():
        emit(key, value)
    for tag, row in zip(["mineral", "fungus"], factory):
        emit(tag+"Level", row["level"])
        emit(tag+"Pct", row["parameters"][0]["valueFloatList"][0]*100)
    attrs = {a["attrType"]: a["attrValue"] for a in stats["Attribute"]["attrs"]}
    for index, label in [(0, "level"), (39, "strength"), (40, "agility"), (41, "intellect"),
                         (42, "will"), (1, "hp"), (2, "attack")]:
        emit(label, int(attrs[index]))
    lines.extend(damage_stats(snapshot))
    emit("trustAgi", sum(n["attributeModifiers"][0]["attrValue"] for n in agi))
    emit("weaponAttack", upgrade["baseAtk"])
    emit("weaponPotential", snapshot["weaponPotential"])
    for idx, (rank, row) in enumerate(zip(gemRanks, weaponSkills), 1):
        emit(f"gemRank{idx}", rank)
        emit(f"weaponSkillLevel{idx}", row["level"])
    emit("weaponAgi", bb(weaponSkills[0])["agi"])
    emit("weaponAtkPct", bb(weaponSkills[1])["atk"]*100)
    fps = 30
    emit("fps", fps)
    emit("weaponInterval", 0.1 * fps)  # 每 0.1 秒最多一次
    for key, value in bb(weaponSkills[2]).items():
        if "dmg_up" in key:
            emit(key + "_permille", value * 1000)
        else:
            emit(key, value * (fps if "duration" in key else 1))
    hunt, shield = [a["dataList"] for a in talents.values()]
    emit("arrowRecoveryFrames", bb(hunt[0]["attachBuff"])["arrow_recover_time"] * fps)
    emit("initialInsight", bb(hunt[0]["attachBuff"])["energy_enterfight"])
    emit("paidPct", hunt[1]["skillBbModifier"]["floatValue"]*100)
    emit("shieldPct", bb(shield[0]["attachBuff"])["damage_resist"]*100)
    emit("shieldCD", bb(shield[0]["attachBuff"])["sheild_cd"]*fps)
    for key, row in skills.items():
        tag = key[len(cid)+1:]
        for attr, value in bb(row).items():
            scale = 100 if ("scale" in attr or "rate" in attr or "slow" in attr or "increase" in attr) else fps if attr == "persistent_time" else 1
            emit(tag+"_"+attr, value*scale)
        if row["costValue"]:
            emit(tag+"_cost", row["costValue"])
        if row["coolDown"]:
            emit(tag+"_cd", row["coolDown"]*fps)
    lines.append("end Typhoeus.Data")
    Path("Endfield/Operators/Typhoeus/Data.lean").write_text("\n".join(lines)+"\n")
