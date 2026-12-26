// Exercise 24.2: no leader at all.
// Two equal workers compete for one database resource record. There is no lease and no
// epoch. Write `workerReserves`, then let TLC decide whether this is safe.
// Run: ./check 24.2
module leaderless {
  pure val Workers = Set(1, 2)
  pure val Tokens = Set(1, 2, 3)

  type Phase = Idle | Busy | Unknown | Created

  // One field for each part of the system.
  type State = {
    database: {                 // the resource record
      phase: Phase, counter: int, active: int,
      worker: int,              // the worker that made the latest reservation
    },
    service: { ready: Set[int] },   // tokens not sent yet; any worker can send them
    network: { inFlight: Set[int], ok: Set[int], failed: Set[int] },
    provider: { created: int },
  }
  var s: State

  action init = s' = {
    database: { phase: Idle, counter: 0, active: 0, worker: 0 },
    service: { ready: Set() },
    network: { inFlight: Set(), ok: Set(), failed: Set() },
    provider: { created: 0 },
  }

  // Worker w reserves the resource record in one transaction and receives a new token,
  // the same way as the leader did in lesson 19, but with no lease to check.
  // Record w in `worker`, and keep counter < 3 so the model stays finite.
  action workerReserves(w) = all {
//S
    s.database.phase == Idle, s.database.counter < 3,
    s' = { ...s,
      database: { phase: Busy, counter: s.database.counter + 1, active: s.database.counter + 1, worker: w },
      service: { ready: s.service.ready.union(Set(s.database.counter + 1)) },
    },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action serviceSends(t) = all {
    s.service.ready.contains(t),
    s' = { ...s,
      service: { ready: s.service.ready.exclude(Set(t)) },
      network: { ...s.network, inFlight: s.network.inFlight.union(Set(t)) },
    },
  }
  action providerCreates(t) = all {
    s.network.inFlight.contains(t),
    s' = { ...s,
      network: { ...s.network, inFlight: s.network.inFlight.exclude(Set(t)), ok: s.network.ok.union(Set(t)) },
      provider: { created: s.provider.created + 1 },
    },
  }
  action providerRefuses(t) = all {
    s.network.inFlight.contains(t),
    s' = { ...s,
      network: { ...s.network, inFlight: s.network.inFlight.exclude(Set(t)), failed: s.network.failed.union(Set(t)) },
    },
  }
  action serviceReadsSuccess(t) = all {
    t == s.database.active, s.network.ok.contains(t), s.database.phase.in(Set(Busy, Unknown)),
    s' = { ...s,
      database: { ...s.database, phase: Created, active: 0 },
      network: { ...s.network, ok: s.network.ok.exclude(Set(t)) },
    },
  }
  action serviceReadsRefusal(t) = all {
    t == s.database.active, s.network.failed.contains(t), s.database.phase.in(Set(Busy, Unknown)),
    s' = { ...s,
      database: { ...s.database, phase: Idle, active: 0 },
      network: { ...s.network, failed: s.network.failed.exclude(Set(t)) },
    },
  }
  // A token in ready or a reply is lost.
  action tokenOrReplyLost(t) = all {
    s.service.ready.union(s.network.ok).union(s.network.failed).contains(t),
    s' = { ...s,
      service: { ready: s.service.ready.exclude(Set(t)) },
      network: { ...s.network, ok: s.network.ok.exclude(Set(t)), failed: s.network.failed.exclude(Set(t)) },
    },
  }
  action timeoutFires = all {
    s.database.phase == Busy,
    s' = { ...s, database: { ...s.database, phase: Unknown } },
  }

  action step = {
    nondet w = Workers.oneOf()
    nondet t = Tokens.oneOf()
    any {
      workerReserves(w), serviceSends(t), providerCreates(t), providerRefuses(t),
      serviceReadsSuccess(t), serviceReadsRefusal(t), tokenOrReplyLost(t), timeoutFires,
      s' = s,
    }
  }

  invariant effectBudget = s.provider.created + s.service.ready.size() + s.network.inFlight.size() <= 1
  observation bothWorked = s.database.worker == 2 and s.database.counter > 1 and s.database.phase == Created
}
