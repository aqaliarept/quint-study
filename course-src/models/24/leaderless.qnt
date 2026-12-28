// Exercise 24.2: no leader at all.
// Two equal workers compete for one database resource record. There is no lease and no
// epoch. Write `workerReserves`, then let TLC decide whether this is safe.
// Run: ./check 24.2
module leaderless {
  pure val Workers = Set(1, 2)
  pure val Tokens = Set(1, 2, 3)

  type Phase = Idle | Busy | Unknown | Created

  var database: {                 // the resource record
    phase: Phase,
    counter: int,
    worker: int,                  // the worker that made the latest reservation
  }
  var service: { ready: Set[int] }   // tokens not sent yet; any worker can send them
  var network: {
    inFlight: Set[int],
    ok: Set[int],
    failed: Set[int],
  }
  var provider: { created: int }

  action init = all {
    database' = {
      phase: Idle,
      counter: 0,
      worker: 0,
    },
    service' = { ready: Set() },
    network' = {
      inFlight: Set(),
      ok: Set(),
      failed: Set(),
    },
    provider' = { created: 0 },
  }

  // Worker w reserves the resource record in one transaction and receives a new token,
  // the same way as the leader did in lesson 19, but with no lease to check.
  // Record w in `worker`, and keep counter < 3 so the model stays finite.
  action workerReserves(w) = all {
//S
    database.phase == Idle,
    database.counter < 3,
    database' = {
      phase: Busy,
      counter: database.counter + 1,
      worker: w,
    },
    service' = { ready: service.ready.union(Set(database.counter + 1)) },
    network' = network,
    provider' = provider,
//T
//~    false, // TODO
//~    database' = database,
//~    service' = service,
//~    network' = network,
//~    provider' = provider,
//E
  }

  action serviceSends(t) = all {
    service.ready.contains(t),
    database' = database,
    service' = { ready: service.ready.exclude(Set(t)) },
    network' = {
      ...network,
      inFlight: network.inFlight.union(Set(t)),
    },
    provider' = provider,
  }
  action providerCreates(t) = all {
    network.inFlight.contains(t),
    database' = database,
    service' = service,
    network' = {
      ...network,
      inFlight: network.inFlight.exclude(Set(t)),
      ok: network.ok.union(Set(t)),
    },
    provider' = { created: provider.created + 1 },
  }
  action providerRefuses(t) = all {
    network.inFlight.contains(t),
    database' = database,
    service' = service,
    network' = {
      ...network,
      inFlight: network.inFlight.exclude(Set(t)),
      failed: network.failed.union(Set(t)),
    },
    provider' = provider,
  }
  action serviceReadsSuccess(t) = all {
    t == database.counter,
    network.ok.contains(t),
    database.phase.in(Set(Busy, Unknown)),
    database' = {
      ...database,
      phase: Created,
    },
    service' = service,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(t)),
    },
    provider' = provider,
  }
  action serviceReadsRefusal(t) = all {
    t == database.counter,
    network.failed.contains(t),
    database.phase.in(Set(Busy, Unknown)),
    database' = {
      ...database,
      phase: Idle,
    },
    service' = service,
    network' = {
      ...network,
      failed: network.failed.exclude(Set(t)),
    },
    provider' = provider,
  }
  // A service instance crashes and loses a token that it has not sent.
  action serviceCrashesBeforeSend(t) = all {
    service.ready.contains(t),
    database' = database,
    service' = { ready: service.ready.exclude(Set(t)) },
    network' = network,
    provider' = provider,
  }
  action replyLost(t) = all {
    network.ok.contains(t) or network.failed.contains(t),
    database' = database,
    service' = service,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(t)),
      failed: network.failed.exclude(Set(t)),
    },
    provider' = provider,
  }
  action timeoutFires = all {
    database.phase == Busy,
    database' = {
      ...database,
      phase: Unknown,
    },
    service' = service,
    network' = network,
    provider' = provider,
  }

  action step = {
    nondet w = Workers.oneOf()
    nondet t = Tokens.oneOf()
    any {
      workerReserves(w),
      serviceSends(t),
      providerCreates(t),
      providerRefuses(t),
      serviceReadsSuccess(t),
      serviceReadsRefusal(t),
      serviceCrashesBeforeSend(t),
      replyLost(t),
      timeoutFires,
      all {
        database' = database,
        service' = service,
        network' = network,
        provider' = provider,
      },
    }
  }

  invariant effectBudget = provider.created + service.ready.size() + network.inFlight.size() <= 1
  observation worker2FinishesRetry = database.worker == 2 and database.counter > 1 and database.phase == Created
}
