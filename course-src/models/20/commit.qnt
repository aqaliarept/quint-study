// Exercise 20.1: "did my COMMIT succeed?"  Run: ./check 20.1
module commit {
  pure val Pods = Set(1, 2)

  // What a pod's MEMORY says. A restart erases it.
  type Memory = Nothing | Asked | Unsure | MaySend | Sent | Restarted

  type State = {
    row: int,               // database: whose request reserved the row, 0 = Idle
    memory: int -> Memory,
    sent: int,              // requests sent so far, by all pods (only for the bound)
    inFlight: int, created: int,
  }
  var s: State

  action init = s' = { row: 0, memory: Pods.mapBy(_ => Nothing), sent: 0, inFlight: 0, created: 0 }

  def remember(p, m) = s.memory.set(p, m)

  action ask(p) = all { s.memory.get(p) == Nothing, s' = { ...s, memory: remember(p, Asked) } }

  // The database commits, and p hears about it.
  action commitOk(p) = all {
    s.memory.get(p) == Asked, s.row == 0,
    s' = { ...s, row: p, memory: remember(p, MaySend) },
  }
  // The database commits, but the acknowledgement is lost.
  action commitAckLost(p) = all {
    s.memory.get(p) == Asked, s.row == 0,
    s' = { ...s, row: p, memory: remember(p, Unsure) },
  }
  // The connection breaks before the commit. To p this looks the same.
  action commitNeverHappened(p) = all {
    s.memory.get(p) == Asked, s' = { ...s, memory: remember(p, Unsure) },
  }
  action refused(p) = all {
    s.memory.get(p) == Asked, s.row != 0, s' = { ...s, memory: remember(p, Nothing) },
  }

  // (a) Pod p does not know whether its commit happened. It reconnects,
  //     reads the row, and finds its own reservation there.
  action foundMine(p) = all {
//S
    s.memory.get(p) == Unsure, s.row == p,
    s' = { ...s, memory: remember(p, MaySend) },
//T
    false, s' = { ...s }, // TODO
//E
  }
  // (b) Pod p does not know whether its commit happened. It reads the row,
  //     and the row is not its own reservation.
  action foundNotMine(p) = all {
//S
    s.memory.get(p) == Unsure, s.row != p,
    s' = { ...s, memory: remember(p, Nothing) },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // Bound: at most 2 requests are ever sent, so TLC finishes even when an
  // unsafe step sends again and again. A duplicate needs only 2.
  action send(p) = all {
    s.memory.get(p) == MaySend, s.sent < 2,
    s' = { ...s, memory: remember(p, Sent), sent: s.sent + 1, inFlight: s.inFlight + 1 },
  }
  action apiCreate = all {
    s.inFlight > 0, s' = { ...s, inFlight: s.inFlight - 1, created: s.created + 1 },
  }
  action restart(p) = all {
    s.memory.get(p) != Restarted, s' = { ...s, memory: remember(p, Restarted) },
  }

  action step = {
    nondet p = Pods.oneOf()
    any {
      ask(p), commitOk(p), commitAckLost(p), commitNeverHappened(p), refused(p),
      foundMine(p), foundNotMine(p), send(p), apiCreate, restart(p), s' = s,
    }
  }

  // Tempting 1: "RETURNING gave me a number, so I can send."
  action sendWhileUnsure(p) = all {
    s.memory.get(p) == Unsure, s.sent < 2,
    s' = { ...s, memory: remember(p, Sent), sent: s.sent + 1, inFlight: s.inFlight + 1 },
  }
  action hastyStep = { nondet p = Pods.oneOf() any { step, sendWhileUnsure(p) } }

  // Tempting 2: "I restarted, and the row is mine, so I carry on."
  action resumeAfterRestart(p) = all {
    s.memory.get(p) == Restarted, s.row == p,
    s' = { ...s, memory: remember(p, MaySend) },
  }
  action resumeStep = { nondet p = Pods.oneOf() any { step, resumeAfterRestart(p) } }

  // (c) Resources that exist plus requests in flight: never more than one.
//S
  invariant oneEffect = s.created + s.inFlight <= 1
//T
  invariant oneEffect = true // TODO
//E
}
