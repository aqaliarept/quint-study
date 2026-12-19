// Exercise 10.1: the lock that disappears.
// `lockStep` holds a row lock (SELECT ... FOR UPDATE) during the HTTP call.
// 1. Watch it fail: quint run exercises/10/dblock.qnt --step=lockStep
// 2. Write reserve and complete for the durable version, used by `step`.
// Run: ./check 10.1
module dblock {
  pure val Pods = Set(1, 2)
  type Row = Idle | Busy | Done

  type State = {
    row: Row,             // committed state of the row
    lockedBy: int,        // who holds the row lock, 0 = nobody
    maySend: Set[int],    // pods that BELIEVE they may send
    inFlight: Set[int], ok: Set[int],
    attempts: int, created: int,
  }
  var s: State

  action init = s' = {
    row: Idle, lockedBy: 0, maySend: Set(), inFlight: Set(), ok: Set(), attempts: 0, created: 0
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
    s.lockedBy == 0, s.row == Idle, s.attempts < 3,
    s' = { ...s, lockedBy: p, maySend: s.maySend.union(Set(p)), attempts: s.attempts + 1 },
  }
  action finishAndUnlock(p) = all {
    s.lockedBy == p, s.ok.contains(p),
    s' = { ...s, row: Done, lockedBy: 0, ok: s.ok.exclude(Set(p)) },
  }
  action lockStep = {
    nondet p = Pods.oneOf()
    any { lockAndGo(p), sessionLost, send(p), apiCreate(p), finishAndUnlock(p), s' = s }
  }

  // --- version 2: two short transactions, nothing held in between ---

  // Commit Busy. Same conditions as lockAndGo, but take no lasting lock:
  // after this step lockedBy is still 0. p may send; attempts grows by one.
  action reserve(p) = all {
//S
    s.lockedBy == 0, s.row == Idle, s.attempts < 3,
    s' = { ...s, row: Busy, maySend: s.maySend.union(Set(p)), attempts: s.attempts + 1 },
//T
    false, s' = { ...s, attempts: s.attempts }, // TODO
//E
  }

  // The row is Busy and p has its reply: the row becomes Done, the reply is used.
  action complete(p) = all {
//S
    s.row == Busy, s.ok.contains(p),
    s' = { ...s, row: Done, ok: s.ok.exclude(Set(p)) },
//T
    false, s' = { ...s, attempts: s.attempts }, // TODO
//E
  }

  action step = {
    nondet p = Pods.oneOf()
    any { reserve(p), sessionLost, send(p), apiCreate(p), complete(p), s' = s }
  }

  invariant noDuplicateResource = s.created <= 1
  observation provisioned = s.row == Done   // the work can be done
}
