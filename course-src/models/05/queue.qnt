// Exercises 5.1 and 5.2: records, sets and nondeterministic choice.
// A counter at a service desk: tickets wait, get served, and may be sent back.
// Run: ./check 5.1   then   ./check 5.2
module queue {
  type State = {
    waiting: Set[int],   // tickets in the queue
    served: Set[int],    // tickets that were served
    total: int,          // how many times the desk has served a ticket
  }
  var s: State

  pure val Tickets = 1.to(3)

  action init = s' = { waiting: Tickets, served: Set(), total: 0 }

  // 5.1: ticket t leaves waiting, enters served, and total grows by one.
  // At most 5 serves in total (keeps the state space finite).
  action serve(t) = all {
//S
    s.waiting.contains(t), s.total < 5,
    s' = { ...s, waiting: s.waiting.exclude(Set(t)), served: s.served.union(Set(t)), total: s.total + 1 },
//T
    false, // TODO guard
    s' = { ...s, total: s.total }, // TODO update
//E
  }

  // 5.2: a served ticket t goes back to waiting. total does not change.
  action requeue(t) = all {
//S
    s.served.contains(t),
    s' = { ...s, served: s.served.exclude(Set(t)), waiting: s.waiting.union(Set(t)) },
//T
    false, // TODO guard
    s' = { ...s, total: s.total }, // TODO update
//E
  }

  // 5.2: pick the ticket for serve from s.waiting and the ticket for requeue
  // from s.served, each inside its own branch.
  action step = any {
//S
    all { s.waiting != Set(), { nondet t = s.waiting.oneOf() serve(t) } },
    all { s.served != Set(), { nondet t = s.served.oneOf() requeue(t) } },
//T
    { nondet t = Tickets.oneOf() serve(t) },
//E
  }

  // 5.1: every ticket is in waiting or in served.
  invariant everyTicketKept =
//S
    s.waiting.union(s.served) == Tickets
//T
    true // TODO
//E

  invariant noTicketTwice = s.waiting.intersect(s.served) == Set()
  observation servedAgain = s.total > Tickets.size()   // more serves than tickets
}
