# lean4End Development Guide

[中文](DEVELOPMENT.md) · **English**

To change one assumption for an existing team, see the [combo timing experiment (Chinese)](docs/teams/TyphoeusNature.md#改变连携输入时间). To model a new team, use the [Typhoeus Nature team](Endfield/Teams/TyphoeusNature/) as a reference.

## Adding a team

1. **Define the comparison.** Specify the controlled operator, builds, starting resources, allowed actions, and end conditions. The Nature team example requires all four operators to trigger their combo skills in a single-target opener. It ranks rotations by DPS from enemy spawn. If you start the clock when the player touches the light point, include the wait before spawn in the elapsed time.
2. **Get one known rotation working.** Create a dedicated namespace under `Endfield/Teams/<Name>/`. Use [State](Endfield/Teams/TyphoeusNature/State.lean) to represent the team and its actions, [Effects](Endfield/Teams/TyphoeusNature/Effects.lean) to resolve teammate triggers and damage, and [Cycle](Endfield/Teams/TyphoeusNature/Cycle.lean) to advance time and check end conditions. Use `#guard` to check SP, combo eligibility, and cooldowns before and after key actions. See the [team checks](checks/Teams/TyphoeusNature.lean).
3. **Expand the search.** Follow [Plans](Endfield/Teams/TyphoeusNature/Plans.lean) to specify which actions can change places or be inserted. The evaluator passed to [RotationSearch.maximize](Endfield/Core/Search.lean) returns `none` for invalid rotations and `some (damageScore, elapsedFrames)` for valid ones. The search ranks candidates by damage score per frame and skips zero-frame rotations.
4. **Verify and document the result.** Cover boundary cases in `checks/Teams/<Name>.lean`. Record the rotation, search space, and assumptions that need in-game testing in `docs/teams/<Name>.md`. To prove optimality, follow [Search](Endfield/Teams/TyphoeusNature/Search.lean). Prove an upper bound for the candidate set and show that a candidate attains it. Revisit the proof whenever you change the candidates, initial state, or timing.

## Operator models

Check [Operators](Endfield/Operators/) for mechanics you can reuse. Follow the [operator modeling guide (Chinese)](.agents/skills/endfield-operator/SKILL.md) to add missing operators. Keep each operator’s own rules in `Model.lean` and interactions between operators in the team directory. Scripts generate `Data.lean` and `Actions.lean`.

## Damage calculations

Reuse [Damage.lean](Endfield/Core/Damage.lean) and its [worked examples](checks/Core/Damage.lean). The default target has 100 DEF, zero resistance, and no stagger. Expected damage assumes a 5% critical hit rate and 50% bonus critical damage. Use 1 for 100% and express resistance in points. Pass the buffs and debuffs active at the moment each hit lands. Calculations use rational numbers and omit the game client’s display rounding.

## Running checks and regenerating data

Choose checks that cover your changes. After editing an imported module, rebuild the relevant dependencies with Lake. For the Nature team, run the following commands from the repository root.

```sh
lake build Endfield.Teams.TyphoeusNature.Plans
lake env lean checks/Teams/TyphoeusNature.lean
lake env lean Endfield/Teams/TyphoeusNature/Search.lean
```

For changes to shared damage calculations, run `lake env lean checks/Core/Damage.lean`. For changes to the search algorithm, run `lake env lean checks/Core/Search.lean`.

The repository includes [data snapshots](data/). You only need Python 3 and curl to regenerate them. Generate the operator stats first, then extract action timings.

```sh
python3 scripts/snapshot.py
python3 scripts/team_data.py
python3 scripts/action_data.py
```

The scripts reuse cached files in `.lake/ake` and `.lake/actions`. [snapshot.py](scripts/snapshot.py) pins the table version, so rerunning the scripts keeps the same version. If the SHA-256 digest of an action file changes, inspect the source differences before proceeding.
