import Endfield.Core.Damage
import Endfield.Operators.Liino.Data
import Endfield.Operators.Liino.Actions

namespace Squad
open Damage

def Liino.panelAttack (bonus : Rat) :=
  Damage.attack Liino.baseAtk ((Liino.mainStat + Liino.wp_will : Rat) * (1 + pm Liino.wp_primary_attr_up))
    Liino.subStat bonus 0

def Liino.canLink (singing abnormal : Bool) (ready now : Nat) : Bool :=
  singing && abnormal && now ≥ ready

end Squad
