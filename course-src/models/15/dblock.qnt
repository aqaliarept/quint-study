// Exercise 15.1: the lock that disappears.
// `lockStep` holds a row lock (SELECT ... FOR UPDATE) during the HTTP call.
// 1. Watch it fail: quint run exercises/15/dblock.qnt --step=lockStep
// 2. Write reserve and complete for the durable version, used by `step`.
// Run: ./check 15.1
module dblock {
  pure val ServiceInstances = Set(1, 2)
  type ResourceRecord = Idle | Busy | Done

  type State = {
    record: ResourceRecord,             // committed state of the resource record
    lockedBy: int,        // who holds the row lock, 0 = nobody
    maySend: Set[int],    // service instances that BELIEVE they may send
    inFlight: Set[int], ok: Set[int],
    attempts: int, created: int,
  }
  var s: State

  action init = s' = {
    record: Idle, lockedBy: 0, maySend: Set(), inFlight: Set(), ok: Set(), attempts: 0, created: 0
  }

  // --- the network, the same for both versions ---
  action send(p) = all {
    s.maySend.contains(p),
    s' = { ...s, maySend: s.maySend.exclude(Set(p)), inFlight: s.inFlight.union(Set(p)) },
  }
  action apiCreate(p) = all {
    s.inFlight.contains(p),
    s' = { ...s, inFlight: s.inFlight.exclude(Set(p)), ok: s.ok.union(Set(p)), created: s.created + 1 },
  }

  // The session dies: PostgreSQL rolls back and frees the lock. Nobody tells p.
  action sessionLost = all { s.lockedBy != 0, s' = { ...s, lockedBy: 0 } }

  // --- version 1: one transaction around everything ---
  action lockAndGo(p) = all {
    s.lockedBy == 0, s.record == Idle, s.attempts < 3,
    s' = { ...s, lockedBy: p, maySend: s.maySend.union(Set(p)), attempts: s.attempts + 1 },
  }
  action finishAndUnlock(p) = all {
    s.lockedBy == p, s.ok.contains(p),
    s' = { ...s, record: Done, lockedBy: 0, ok: s.ok.exclude(Set(p)) },
  }
  action lockStep = {
    nondet p = ServiceInstances.oneOf()
    any { lockAndGo(p), sessionLost, send(p), apiCreate(p), finishAndUnlock(p), s' = s }
  }

  // --- version 2: two short transactions, nothing held in between ---

  // First short transaction: service instance p claims the resource record for its request and commits.
  // The transaction ends here, so no lock is held while p sends its request.
  // Count each claim in attempts: the model allows at most 3.
  action reserve(p) = all {
//S
    s.lockedBy == 0, s.record == Idle, s.attempts < 3,
    s' = { ...s, record: Busy, maySend: s.maySend.union(Set(p)), attempts: s.attempts + 1 },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // Second short transaction: service instance p has the reply to its request and records
  // that the work is done.
  action complete(p) = all {
//S
    s.record == Busy, s.ok.contains(p),
    s' = { ...s, record: Done, ok: s.ok.exclude(Set(p)) },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any { reserve(p), sessionLost, send(p), apiCreate(p), complete(p), s' = s }
  }

  invariant noDuplicateResource = s.created <= 1
  observation provisioned = s.record == Done   // the work can be done
}
