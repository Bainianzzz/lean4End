<p align="center">
  <img src="docs/assets/hero.png" alt="Lean4End · Lean 4 × Arknights: Endfield" width="100%">
</p>

<h1 align="center">lean4End · Team Planner for Arknights: Endfield</h1>

<p align="center">Our sincere thanks to everyone in the Endfield community who builds tools or shares resources</p>

<p align="center"><a href="README.md">中文</a> · <strong>English</strong></p>

lean4End helps you analyze team compositions and skill rotations in *Arknights: Endfield* with an AI coding assistant. Explore what triggers each combo skill, where the team runs short of SP, and which actions have the biggest impact on damage.

## Getting started

Open the repository in an AI coding assistant that can read files, edit code, and run commands. Describe the team you want to study, a strategy you want to try, or a rotation you want to optimize. For example, you could ask:

> Find the highest-DPS rotation for Typhoeus, Jue, Liino, and Ardelia without using any ultimates.

The assistant models operator mechanics and team interactions, then generates candidate rotations. Lean 4 checks each rotation frame by frame, calculates expected damage, and verifies which candidate performs best. You can also ask the assistant to turn a rotation into an [Endaxis project file](.agents/skills/endaxis-json/SKILL.md) using the linked Chinese guide.

Teams share the [damage, timing, and search modules](Endfield/Core/). For a new lineup, have the assistant follow the [operator modeling guide (Chinese)](.agents/skills/endfield-operator/SKILL.md) to add missing mechanics, then use the [development guide](DEVELOPMENT.en.md#adding-a-team) to define team interactions and the search space.

## Limitations

The project currently models four operators only: Typhoeus, Jue, Ardelia, and Liino. The Typhoeus Nature team is the only complete team example. This is a hobby project for entertainment. Treat the results as model predictions, with no guarantee of in-game performance.

## Example: Typhoeus Nature team

Typhoeus, Jue, Ardelia, and Liino face a single target in an opening rotation without ultimates.

[Rotation and gameplay limitations (Chinese)](docs/teams/TyphoeusNature.md) · [Solo mechanics (Chinese)](docs/operators/Typhoeus.md) · [Lean proof](Endfield/Teams/TyphoeusNature/Search.lean)

<details>
<summary>Reproduce the search results</summary>

Install [Lean 4 and Lake](https://lean-lang.org/install/), then run these commands from the repository root. The project pins the Lean version in [lean-toolchain](lean-toolchain) and includes the required data.

```sh
lake build Endfield.Teams.TyphoeusNature.Plans
lake env lean Endfield/Teams/TyphoeusNature/Search.lean
```

</details>

## Data sources and tools

Thank you again to everyone in the Endfield community who develops tools or contributes resources.

| Resource | How lean4End uses it |
| --- | --- |
| [AKEData](https://www.akedata.wiki/?plugin=v3_character&id=chr_0034_typhoea) · [Version manifest](https://data.akedata.wiki/manifest.json) | Operator, weapon, and skill tables come from version 1.7.2, hotfix `12641590-7`. The scripts extract action timings separately from [SkillData](https://www.akedata.wiki/?plugin=v3_skill&id=chr_0034_typhoea_attack1&level=12) and save them in the [timeline snapshot](data/actions.json). |
| [666bj’s introduction to Endfield mechanics](https://bbs.nga.cn/read.php?tid=46094556) | The [damage formulas](Endfield/Core/Damage.lean) follow sections 1 and 2 of the original NGA post. |
| [AKE code analysis](https://t.me/s/shiroha_leaks_ake?before=266) | Supports the assumption that Typhoeus starts with four arrows. |
| [Endaxis](https://www.end-axis.com/) | A visual rotation planner. The repository includes a [guide to the v4 import format and a sample project (Chinese)](.agents/skills/endaxis-json/SKILL.md). |

See the [development guide](DEVELOPMENT.en.md) to check damage calculations or regenerate data snapshots with Python 3 and curl.
