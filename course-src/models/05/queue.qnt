// Exercises 5.3 and 5.4: parameters, nondet and choosing from the state.
// A counter at a service desk: tickets queue, get served, and may be sent back.
// Run: ./check 5.3   then   ./check 5.4
module queue {
  // 5.3: the named value Tickets: the tickets 1 to 3.
//S
  pure val Tickets = 1.to(3)
//T
//~  pure val Tickets: Set[int] = Set() // TODO
//E

  type State = {
    queued: Set[int],   // tickets in the queue
    served: Set[int],    // tickets that were served
    total: int,          // how many times the desk has served a ticket
  }
  var s: State

  action init = s' = { queued: Tickets, served: Set(), total: 0 }

  // 5.3: write the action serve(t): ticket t must be queued, and total < 5.
  // t leaves queued, enters served, and total grows by one.
//S
  action serve(t) = all {
    s.queued.contains(t),
    s.total < 5,
    s' = {
      ...s,
      queued: s.queued.exclude(Set(t)),
      served: s.served.union(Set(t)),
      total: s.total + 1,
    },
  }
//T
//~  // TODO: action serve(t) = ...
//E

  // 5.4: a served ticket t goes back to queued. total does not change.
  action requeue(t) = all {
//S
    s.served.contains(t),
    s' = {
      ...s,
      served: s.served.exclude(Set(t)),
      queued: s.queued.union(Set(t)),
    },
//T
//~    false, // TODO guard
//~    s' = s, // TODO update
//E
  }

  // 5.3: choose a ticket from Tickets with nondet, and serve it.
  // 5.4: instead, pick the ticket for serve from s.queued and the ticket
  // for requeue from s.served, each inside its own branch.
//S
  action step = any {
    all {
      s.queued != Set(),
      { nondet t = s.queued.oneOf() serve(t) },
    },
    all {
      s.served != Set(),
      { nondet t = s.served.oneOf() requeue(t) },
    },
  }
//T
//~  action step = s' = s // TODO
//E

  // 5.3: every ticket is in queued or in served.
  invariant everyTicketKept =
//S
    s.queued.union(s.served) == Tickets
//T
//~    true // TODO
//E

  invariant noTicketTwice = s.queued.intersect(s.served) == Set()
  observation servedAgain = s.total > Tickets.size()   // more serves than tickets
}
