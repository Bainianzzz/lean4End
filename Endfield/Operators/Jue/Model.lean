import Endfield.Core.Damage
import Endfield.Operators.Jue.Data
import Endfield.Operators.Jue.Actions
import Endfield.Operators.Jue.Wisdom
import Endfield.Operators.Jue.Will

namespace Squad.Jue
open Damage

def isWisdom (wisdom spirit : Rat) : Bool := wisdom.floor ≥ spirit.floor

def hit (wisdom spirit bonus : Rat) (c : Context) (rate : Nat) (buff : Bool) :=
  let atk := Damage.attack baseAtk wisdom spirit (pm wp_atk_up + bonus) 0
  let active := buff && isWisdom wisdom spirit
  regular { c with bonuses := [pm (if active then wp_spell_dmg_up else 0)] } atk (pm rate)

end Squad.Jue
