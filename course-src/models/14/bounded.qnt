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

  // the lease (0 = nobody) and the newest epoch
  var coordination: {
    leaseOwner: int,
    leaseEpoch: int,
  }
  var instances: int -> { localEpoch: int }     // the epoch each service instance was given with its lease

  action init = all {
    coordination' = {
      leaseOwner: 0,
      leaseEpoch: 0,
    },
    instances' = ServiceInstances.mapBy(_ => { localEpoch: 0 }),
  }

  // Service instance p requests the lease. A free lease goes to p with the next epoch;
  // the owner renews and nothing changes; any other request is refused.
  action instanceRequestsLease(p) =
    if (coordination.leaseOwner == 0) all {
//S
      coordination.leaseEpoch < MaxEpoch,
//T
//E
      coordination' = {
        leaseOwner: p,
        leaseEpoch: coordination.leaseEpoch + 1,
      },
      instances' = instances.set(p, { localEpoch: coordination.leaseEpoch + 1 }),
    } else if (coordination.leaseOwner == p) all {
      coordination' = coordination,
      instances' = instances,
    } else all {
      coordination' = coordination,
      instances' = instances.set(p, { localEpoch: 0 }),
    }

  action leaseExpires = all {
    coordination.leaseOwner != 0,
    coordination' = {
      ...coordination,
      leaseOwner: 0,
    },
    instances' = instances,
  }

  // `stutter` changes nothing: the model may remain in any state (see lesson 8).
  action stutter = all {
    coordination' = coordination,
    instances' = instances,
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      instanceRequestsLease(p),
      leaseExpires,
      stutter,
    }
  }

  invariant neverAhead = ServiceInstances.forall(p => instances.get(p).localEpoch <= coordination.leaseEpoch)
}

module bounded3 {
  import bounded(MaxEpoch = 3).*
}

// 14.3: the same model with up to four acquisitions of the lease.
module bounded4 {
//S
  import bounded(MaxEpoch = 4).*
//T
//~  // TODO
//E
}
