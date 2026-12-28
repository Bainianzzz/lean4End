import Endfield.Core.Damage
import Endfield.Operators.Ardelia.Data
import Endfield.Operators.Ardelia.Actions

namespace Squad
open Damage

def Ardelia.panelAttack (bonus : Rat) :=
  Damage.attack Ardelia.baseAtk (Ardelia.mainStat + Ardelia.wp_wisd)
    (Ardelia.subStat * (1 + pm Ardelia.wp_second_attr_up)) bonus 0

def Ardelia.canLink (heavy : Bool) (ready now : Nat) : Bool := heavy && now ≥ ready

end Squad
