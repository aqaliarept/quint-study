// Exercise 9.1: requesting a lease, its expiry, and a leader that does not know it lost.
// Run: ./check 9.1
module lease {
  pure val ServiceInstances = Set(1, 2)

  // Each service instance has its own entry in instances.
  var coordination: { leaseOwner: int }              // the service instance that holds the lease, 0 means nobody
  var instances: int -> { believesLeader: bool }     // what each service instance BELIEVES about itself

  action init = all {
    coordination' = { leaseOwner: 0 },
    instances' = ServiceInstances.mapBy(_ => { believesLeader: false }),
  }

  // Service instance p asks the coordination service for the lease, and the coordination
  // service answers. Three cases:
  // - nobody holds the lease: p gets it and believes that it is the leader;
  // - p holds the lease: the request renews it, and nothing changes;
  // - another service instance holds the lease: the request is refused, and p learns
  //   that it is not the leader.
  action instanceRequestsLease(p) = all {
    false, // TODO: the three cases. Syntax for a map update: m.set(key, value)
    coordination' = coordination,
    instances' = instances,
  }

  // The lease runs out. Who gets told? Decide what may change here.
  action leaseExpires = all {
    false, // TODO
    coordination' = coordination,
    instances' = instances,
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      instanceRequestsLease(p),
      leaseExpires,
    }
  }

  // A zombie: a service instance that believes it is the leader, but does not hold the lease.
  observation zombieExists = false // TODO: ServiceInstances.exists(p => ...)

  // The service instance that holds the lease knows it.
  invariant ownerKnows = true // TODO
}
