// Exercise 12.2: give the model an end.
// TLC visits every reachable state. This model has infinitely many, so
// `quint verify --backend=tlc` would never finish (stop it with Ctrl+C).
// Add a guard using MaxEpoch to ONE action. Run: ./check 12.2
module bounded {
  pure val Pods = Set(1, 2)
  pure val MaxEpoch = 3

  var owner: int
  var epoch: int
  var localEpoch: int -> int

  action init = all { owner' = 0, epoch' = 0, localEpoch' = Pods.mapBy(_ => 0) }

  action elect(p) = all {
    owner == 0,
//S
    epoch < MaxEpoch,
//T
//E
    owner' = p,
    epoch' = epoch + 1,
    localEpoch' = localEpoch.set(p, epoch + 1),
  }

  action expire = all { owner != 0, owner' = 0, epoch' = epoch, localEpoch' = localEpoch }

  // `stay` changes nothing: the model may remain in any state (see lesson 9).
  action stay = all { owner' = owner, epoch' = epoch, localEpoch' = localEpoch }

  action step = {
    nondet p = Pods.oneOf()
    any { elect(p), expire, stay }
  }

  invariant neverAhead = Pods.forall(p => localEpoch.get(p) <= epoch)
}
