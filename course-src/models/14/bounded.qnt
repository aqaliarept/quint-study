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

  var coordination: { owner: int, epoch: int }  // the lease (0 = nobody) and the newest epoch
  var instances: int -> { localEpoch: int }     // the epoch each service instance believes it holds

  action init = all {
    coordination' = {
      owner: 0,
      epoch: 0,
    },
    instances' = ServiceInstances.mapBy(_ => { localEpoch: 0 }),
  }

  // Service instance p requests the lease. A free lease goes to p with the next epoch;
  // the owner renews and nothing changes; any other request is refused.
  action instanceRequestsLease(p) =
    if (coordination.owner == 0) all {
//S
      coordination.epoch < MaxEpoch,
//T
//E
      coordination' = {
        owner: p,
        epoch: coordination.epoch + 1,
      },
      instances' = instances.set(p, { localEpoch: coordination.epoch + 1 }),
    } else if (coordination.owner == p) all {
      coordination' = coordination,
      instances' = instances,
    } else all {
      coordination' = coordination,
      instances' = instances.set(p, { localEpoch: 0 }),
    }

  action leaseExpires = all {
    coordination.owner != 0,
    coordination' = {
      ...coordination,
      owner: 0,
    },
    instances' = instances,
  }

  // `stay` changes nothing: the model may remain in any state (see lesson 9).
  action stay = all {
    coordination' = coordination,
    instances' = instances,
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any { instanceRequestsLease(p), leaseExpires, stay }
  }

  invariant neverAhead = ServiceInstances.forall(p => instances.get(p).localEpoch <= coordination.epoch)
}

module bounded3 {
  import bounded(MaxEpoch = 3).*
}

// 14.3: the same model with up to four acquisitions of the lease.
module bounded4 {
//S
  import bounded(MaxEpoch = 4).*
//T
  // TODO
//E
}
