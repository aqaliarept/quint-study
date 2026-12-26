// Exercise 15.1: the lock that disappears.
// `lockStep` holds a row lock (SELECT ... FOR UPDATE) during the HTTP call.
// 1. Watch it fail: quint run exercises/15/dblock.qnt --step=lockStep
// 2. Write serviceReserves and serviceCompletes for the durable version, used by `step`.
// Run: ./check 15.1
module dblock {
  pure val ServiceInstances = Set(1, 2)
  type ResourceRecord = Idle | Busy | Done

  // One field for each part of the system. Each service instance has its own entry in instances.
  type State = {
    database: {
      record: ResourceRecord,  // committed state of the resource record
      lockedBy: int,           // who holds the row lock, 0 = nobody
      attempts: int,           // claims of the resource record so far (only for the bound)
    },
    instances: int -> { maySend: bool },          // does the service instance BELIEVE it may send
    network: { inFlight: Set[int], ok: Set[int] },
    provider: { created: int },
  }
  var s: State

  action init = s' = {
    database: { record: Idle, lockedBy: 0, attempts: 0 },
    instances: ServiceInstances.mapBy(_ => { maySend: false }),
    network: { inFlight: Set(), ok: Set() },
    provider: { created: 0 },
  }

  // --- the network and the provider, the same for both versions ---
  action serviceSends(p) = all {
    s.instances.get(p).maySend,
    s' = { ...s,
      instances: s.instances.set(p, { maySend: false }),
      network: { ...s.network, inFlight: s.network.inFlight.union(Set(p)) },
    },
  }
  action providerCreates(p) = all {
    s.network.inFlight.contains(p),
    s' = { ...s,
      network: { inFlight: s.network.inFlight.exclude(Set(p)), ok: s.network.ok.union(Set(p)) },
      provider: { created: s.provider.created + 1 },
    },
  }

  // The session dies: PostgreSQL rolls back and frees the lock. Nobody tells p.
  action sessionEnds = all {
    s.database.lockedBy != 0, s' = { ...s, database: { ...s.database, lockedBy: 0 } },
  }

  // --- version 1: one transaction around everything ---
  action serviceLocks(p) = all {
    s.database.lockedBy == 0, s.database.record == Idle, s.database.attempts < 3,
    s' = { ...s,
      database: { ...s.database, lockedBy: p, attempts: s.database.attempts + 1 },
      instances: s.instances.set(p, { maySend: true }),
    },
  }
  action serviceFinishesAndUnlocks(p) = all {
    s.database.lockedBy == p, s.network.ok.contains(p),
    s' = { ...s,
      database: { ...s.database, record: Done, lockedBy: 0 },
      network: { ...s.network, ok: s.network.ok.exclude(Set(p)) },
    },
  }
  action lockStep = {
    nondet p = ServiceInstances.oneOf()
    any {
      serviceLocks(p), sessionEnds, serviceSends(p), providerCreates(p),
      serviceFinishesAndUnlocks(p), s' = s,
    }
  }

  // --- version 2: two short transactions, nothing held in between ---

  // First short transaction: service instance p claims the resource record for its request and commits.
  // The transaction ends here, so no lock is held while p sends its request.
  // Count each claim in database.attempts: the model allows at most 3.
  action serviceReserves(p) = all {
//S
    s.database.lockedBy == 0, s.database.record == Idle, s.database.attempts < 3,
    s' = { ...s,
      database: { ...s.database, record: Busy, attempts: s.database.attempts + 1 },
      instances: s.instances.set(p, { maySend: true }),
    },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // Second short transaction: service instance p has the reply to its request and records
  // that the work is done.
  action serviceCompletes(p) = all {
//S
    s.database.record == Busy, s.network.ok.contains(p),
    s' = { ...s,
      database: { ...s.database, record: Done },
      network: { ...s.network, ok: s.network.ok.exclude(Set(p)) },
    },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any { serviceReserves(p), sessionEnds, serviceSends(p), providerCreates(p), serviceCompletes(p), s' = s }
  }

  invariant noDuplicateResource = s.provider.created <= 1
  observation provisioned = s.database.record == Done   // the work can be done
}
