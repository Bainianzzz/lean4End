import Endfield.Cycle
open Squad Squad.Jue

#guard isWisdom {}
#guard isWisdom { jueIntellect := 300, jueWill := 300 }
#guard !(isWisdom { jueIntellect := 300, jueWill := 301 })
#guard Wisdom.canLink true 1 && !Wisdom.canLink false 1 && Wisdom.canLink false 2
#guard Will.canLink 1 && !Will.canLink 0
#guard (Wisdom.detonate 1).map (·.refund) == some 30
#guard (Wisdom.detonate 0).isNone
#guard Will.fragile 640 == 12/100 && Will.fragile 800 == 12/100
#guard Will.fragile 320 == 8/100
#guard Wisdom.skillRate == 5000 && Will.skillRate == 3000

def result (s : Team) := (step s .jue).map fun t =>
  (t.target.nature, t.cage, t.jueReady, t.jueFragile, t.jueBuffUntil)

#guard result {} == some (1,120,360,4/100,600)
#guard result { jueIntellect := 300, jueWill := 320 } == some (2,180,540,8/100,0)
