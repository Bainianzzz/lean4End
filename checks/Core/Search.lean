import Endfield.Core.Search
open RotationSearch

-- 与具体队伍无关的评分器，排除零时长和非法路线。
def exampleScore : Nat → Option (Nat × Nat)
  | 0 => none
  | 1 => some (999, 0)
  | 2 => some (5, 2)
  | 3 => some (10, 4)
  | _ => some (11, 5)

#guard (maximize [0,1] exampleScore).plan.isNone
#guard (maximize [0,1,2,3,4] exampleScore).plan == some 2
#guard (maximize [0,1,2,3,4] exampleScore).count == 3
