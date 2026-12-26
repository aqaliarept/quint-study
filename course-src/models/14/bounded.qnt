// Exercise 14.2: give the model an end.
// TLC visits every reachable state. This model has infinitely many, so
// `quint verify --backend=tlc` would never finish (stop it with Ctrl+C).
// Add a guard using MaxEpoch to ONE action. The bound is a constant: the module
// bounded3 at the end of this file sets it to 3.
//   quint verify exercises/14/bounded.qnt --main=bounded3 --backend=tlc --invariant=neverAhead
// Run: ./check 14.2
module bounded {
  pure val ServiceInstances = Set(1, 2)
  const MaxEpoch: int

  var owner: int
  var epoch: int
  var localEpoch: int -> int

  action init = all { owner' = 0, epoch' = 0, localEpoch' = ServiceInstances.mapBy(_ => 0) }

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
    nondet p = ServiceInstances.oneOf()
    any { elect(p), expire, stay }
  }

  invariant neverAhead = ServiceInstances.forall(p => localEpoch.get(p) <= epoch)
}

module bounded3 {
  import bounded(MaxEpoch = 3).*
}

// 14.3: the same model with up to four elections.
module bounded4 {
//S
  import bounded(MaxEpoch = 4).*
//T
  // TODO
//E
}
