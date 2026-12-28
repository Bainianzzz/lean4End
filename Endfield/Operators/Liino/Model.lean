import Endfield.Team
import Endfield.Operators.Liino.Actions

namespace Squad
open Typhoeus Damage

def liinoAtk (s : Team) :=
  Damage.attack Liino.baseAtk ((Liino.mainStat + Liino.wp_will : Rat) * (1 + pm Liino.wp_primary_attr_up))
    Liino.subStat (musicBonus s) 0

def Liino.sing (s : Team) : Option Team := do
  let f := s.t.frame
  let x ← spend s Liino.skillCost
  return { x with music := f + Liino.skill_music_duration
                  damage := s.damage + regular (context s false) (liinoAtk s) (pm Liino.skill_display_atk_scale) }

def Liino.songLink (s : Team) : Option Team := do
  let f := s.t.frame
  guard (s.music > f && s.abnormal && f ≥ s.songReady)
  return { s with songReady := f + Liino.linkCD, abnormal := false
                  songEnergy := s.songEnergy + Liino.link_usp
                  refund := f + Liino.atb_return_duration
                  damage := s.damage + regular (context s false) (liinoAtk s) (pm Liino.link_display_atk_scale) }

end Squad
