namespace Actions
structure Timeline where
  duration : Nat
  exclusive : Nat
  next : List Nat
  launch : List Nat
  damage : List Nat
  deriving Repr, Inhabited

def Timeline.chain (t : Timeline) : Nat := t.next.headD t.exclusive
end Actions
