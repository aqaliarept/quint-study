// Exercise 24.2: no leader at all.
// Two equal workers compete for one database resource record. There is no lease and no
// epoch. Write `reserve`, then let TLC decide whether this is safe.
// Run: ./check 24.2
module leaderless {
  pure val Workers = Set(1, 2)
  pure val Tokens = Set(1, 2, 3)

  type Phase = Idle | Busy | Unknown | Created
  type State = {
    phase: Phase, counter: int, active: int,
    worker: int,        // the worker that made the latest reservation
    ready: Set[int], inFlight: Set[int], ok: Set[int], failed: Set[int], created: int,
  }
  var s: State

  action init = s' = {
    phase: Idle, counter: 0, active: 0, worker: 0,
    ready: Set(), inFlight: Set(), ok: Set(), failed: Set(), created: 0
  }

  // Worker w reserves the resource record in one transaction and receives a new token,
  // the same way as the leader did in lesson 19, but with no lease to check.
  // Record w in `worker`, and keep counter < 3 so the model stays finite.
  action reserve(w) = all {
//S
    s.phase == Idle, s.counter < 3,
    s' = { ...s, phase: Busy, counter: s.counter + 1, active: s.counter + 1, worker: w,
           ready: s.ready.union(Set(s.counter + 1)) },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action send(t) = all {
    s.ready.contains(t),
    s' = { ...s, ready: s.ready.exclude(Set(t)), inFlight: s.inFlight.union(Set(t)) },
  }
  action apiCreate(t) = all {
    s.inFlight.contains(t),
    s' = { ...s, inFlight: s.inFlight.exclude(Set(t)), ok: s.ok.union(Set(t)), created: s.created + 1 },
  }
  action apiReject(t) = all {
    s.inFlight.contains(t),
    s' = { ...s, inFlight: s.inFlight.exclude(Set(t)), failed: s.failed.union(Set(t)) },
  }
  action confirmSuccess(t) = all {
    t == s.active, s.ok.contains(t), s.phase.in(Set(Busy, Unknown)),
    s' = { ...s, phase: Created, active: 0, ok: s.ok.exclude(Set(t)) },
  }
  action confirmFailure(t) = all {
    t == s.active, s.failed.contains(t), s.phase.in(Set(Busy, Unknown)),
    s' = { ...s, phase: Idle, active: 0, failed: s.failed.exclude(Set(t)) },
  }
  action lose(t) = all {
    s.ready.union(s.ok).union(s.failed).contains(t),
    s' = { ...s, ready: s.ready.exclude(Set(t)), ok: s.ok.exclude(Set(t)), failed: s.failed.exclude(Set(t)) },
  }
  action timeout = all { s.phase == Busy, s' = { ...s, phase: Unknown } }

  action step = {
    nondet w = Workers.oneOf()
    nondet t = Tokens.oneOf()
    any {
      reserve(w), send(t), apiCreate(t), apiReject(t), confirmSuccess(t), confirmFailure(t),
      lose(t), timeout, s' = s,
    }
  }

  invariant effectBudget = s.created + s.ready.size() + s.inFlight.size() <= 1
  observation bothWorked = s.worker == 2 and s.counter > 1 and s.phase == Created
}
