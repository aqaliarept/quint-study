// Exercise 9.1: election, expiry, and a leader that does not know it lost.
// Run: ./check 9.1
module lease {
  pure val ServiceInstances = Set(1, 2)
  pure val MaxEpoch = 3

  // Each service instance has its own entry in instances.
  var coordination: { leaseOwner: int, epoch: int }  // the lease (0 means nobody) and the newest generation
  var instances: int -> { localEpoch: int }          // the generation each service instance BELIEVES it holds

  action init = all {
    coordination' = {
      leaseOwner: 0,
      epoch: 0,
    },
    instances' = ServiceInstances.mapBy(_ => { localEpoch: 0 }),
  }

  // The coordination service elects service instance p. An election takes place only while
  // nobody holds the lease, and the model stops after MaxEpoch elections.
  action coordinationElects(p) = all {
    false, // TODO guards
    // TODO update. Syntax for a map update: m.set(key, value)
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
    any { coordinationElects(p), leaseExpires }
  }

  // Some service instance that was a leader once still believes in an older generation
  // than the newest leader.
  observation staleLeaderExists = false // TODO: ServiceInstances.exists(p => ...)

  // No two service instances ever hold the same non-zero generation.
  invariant epochsUnique = true // TODO: two nested foralls
}
