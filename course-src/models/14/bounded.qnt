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

  // One field for each part of the system, as in lesson 9.
  type State = {
    coordination: { owner: int, epoch: int },  // the lease (0 = nobody) and the newest epoch
    instances: int -> { localEpoch: int },     // the epoch each service instance believes it holds
  }
  var s: State

  action init = s' = {
    coordination: { owner: 0, epoch: 0 },
    instances: ServiceInstances.mapBy(_ => { localEpoch: 0 }),
  }

  action coordinationElects(p) = all {
    s.coordination.owner == 0,
//S
    s.coordination.epoch < MaxEpoch,
//T
//E
    s' = {
      coordination: { owner: p, epoch: s.coordination.epoch + 1 },
      instances: s.instances.set(p, { localEpoch: s.coordination.epoch + 1 }),
    },
  }

  action leaseExpires = all {
    s.coordination.owner != 0, s' = { ...s, coordination: { ...s.coordination, owner: 0 } },
  }

  // `stay` changes nothing: the model may remain in any state (see lesson 9).
  action stay = s' = s

  action step = {
    nondet p = ServiceInstances.oneOf()
    any { coordinationElects(p), leaseExpires, stay }
  }

  invariant neverAhead = ServiceInstances.forall(p => s.instances.get(p).localEpoch <= s.coordination.epoch)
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
