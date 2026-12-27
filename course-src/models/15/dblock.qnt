// Exercises 15.1 and 15.2: two ways to guard the call to the provider.
// 15.1: `lockStep` is solution 1, a row lock (SELECT ... FOR UPDATE) held during the HTTP call.
//       Test it: quint verify exercises/15/dblock.qnt --backend=tlc --invariant=noDuplicateResource --step=lockStep
// 15.2: write serviceReserves and serviceCompletes, solution 2, used by `step`.
//       serviceBeginsReservation is given: it opens the first short transaction.
// Run: ./check 15.1, then ./check 15.2
module dblock {
  pure val ServiceInstances = Set(1, 2)
  type Phase = Idle | Busy | Created

  // Each service instance has its own entry in instances.
  var database: {
    phase: Phase,            // committed phase of the resource record
    lockedBy: int,           // who holds the row lock, 0 = nobody
    attempts: int,           // claims of the resource record so far (only for the bound)
  }
  var instances: int -> { maySend: bool }          // does the service instance BELIEVE it may send
  var network: { inFlight: Set[int], ok: Set[int] }
  var provider: { created: int }

  action init = all {
    database' = {
      phase: Idle,
      lockedBy: 0,
      attempts: 0,
    },
    instances' = ServiceInstances.mapBy(_ => { maySend: false }),
    network' = {
      inFlight: Set(),
      ok: Set(),
    },
    provider' = { created: 0 },
  }

  // --- the network and the provider, the same for both versions ---
  action serviceSends(p) = all {
    instances.get(p).maySend,
    database' = database,
    instances' = instances.set(p, { maySend: false }),
    network' = {
      ...network,
      inFlight: network.inFlight.union(Set(p)),
    },
    provider' = provider,
  }
  action providerCreates(p) = all {
    network.inFlight.contains(p),
    database' = database,
    instances' = instances,
    network' = {
      inFlight: network.inFlight.exclude(Set(p)),
      ok: network.ok.union(Set(p)),
    },
    provider' = { created: provider.created + 1 },
  }

  // The session that holds the row lock dies: PostgreSQL rolls back the open
  // transaction and frees the lock. Nobody tells the service instance.
  action sessionEnds = all {
    database.lockedBy != 0,
    database' = {
      ...database,
      lockedBy: 0,
    },
    instances' = instances,
    network' = network,
    provider' = provider,
  }

  // --- solution 1: one transaction around everything ---
  action serviceLocks(p) = all {
    database.lockedBy == 0, database.phase == Idle, database.attempts < 3,
    database' = {
      ...database,
      lockedBy: p,
      attempts: database.attempts + 1,
    },
    instances' = instances.set(p, { maySend: true }),
    network' = network,
    provider' = provider,
  }
  action serviceFinishesAndUnlocks(p) = all {
    database.lockedBy == p, network.ok.contains(p),
    database' = {
      ...database,
      phase: Created,
      lockedBy: 0,
    },
    instances' = instances,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(p)),
    },
    provider' = provider,
  }
  action lockStep = {
    nondet p = ServiceInstances.oneOf()
    any {
      serviceLocks(p),
      sessionEnds,
      serviceSends(p),
      providerCreates(p),
      serviceFinishesAndUnlocks(p),
      all {
        database' = database,
        instances' = instances,
        network' = network,
        provider' = provider,
      },
    }
  }

  // --- solution 2: two short transactions, nothing held in between ---

  // First short transaction, part 1 (given): service instance p opens the transaction and
  // runs UPDATE ... SET phase = 'BUSY' WHERE phase = 'IDLE'. The update holds the row lock
  // until COMMIT; nothing is committed yet. Each claim counts in database.attempts (at most 3).
  action serviceBeginsReservation(p) = all {
    database.lockedBy == 0, database.phase == Idle, database.attempts < 3,
    database' = {
      ...database,
      lockedBy: p,
      attempts: database.attempts + 1,
    },
    instances' = instances,
    network' = network,
    provider' = provider,
  }

  // First short transaction, part 2: service instance p commits. Busy is now a committed
  // value, the row lock is released, and p learns that it may send its request.
  // A transaction whose session has ended cannot commit.
  action serviceReserves(p) = all {
//S
    database.lockedBy == p,
    database' = {
      ...database,
      phase: Busy,
      lockedBy: 0,
    },
    instances' = instances.set(p, { maySend: true }),
    network' = network,
    provider' = provider,
//T
    false, // TODO
    database' = database,
    instances' = instances,
    network' = network,
    provider' = provider,
//E
  }

  // Second short transaction: service instance p has the reply to its request and records
  // that the work is done.
  action serviceCompletes(p) = all {
//S
    database.phase == Busy, network.ok.contains(p),
    database' = {
      ...database,
      phase: Created,
    },
    instances' = instances,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(p)),
    },
    provider' = provider,
//T
    false, // TODO
    database' = database,
    instances' = instances,
    network' = network,
    provider' = provider,
//E
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      serviceBeginsReservation(p),
      serviceReserves(p),
      sessionEnds,
      serviceSends(p),
      providerCreates(p),
      serviceCompletes(p),
      all {
        database' = database,
        instances' = instances,
        network' = network,
        provider' = provider,
      },
    }
  }

  invariant noDuplicateResource = provider.created <= 1
  observation provisioned = database.phase == Created   // the work can be done
}
