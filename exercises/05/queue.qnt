// Exercises 5.3 and 5.4: parameters, nondet and choosing from the state.
// A counter at a service desk: tickets wait, get served, and may be sent back.
// Run: ./check 5.3   then   ./check 5.4
module queue {
  // 5.3: the constant Tickets: the tickets 1 to 3.
  pure val Tickets: Set[int] = Set() // TODO

  type State = {
    waiting: Set[int],   // tickets in the queue
    served: Set[int],    // tickets that were served
    total: int,          // how many times the desk has served a ticket
  }
  var s: State

  action init = s' = { waiting: Tickets, served: Set(), total: 0 }

  // 5.3: write the action serve(t): ticket t must be waiting, and total < 5.
  // t leaves waiting, enters served, and total grows by one.
  // TODO: action serve(t) = ...

  // 5.4: a served ticket t goes back to waiting. total does not change.
  action requeue(t) = all {
    false, // TODO guard
    s' = s, // TODO update
  }

  // 5.3: choose a ticket from Tickets with nondet, and serve it.
  // 5.4: instead, pick the ticket for serve from s.waiting and the ticket
  // for requeue from s.served, each inside its own branch.
  action step = s' = s // TODO

  // 5.3: every ticket is in waiting or in served.
  invariant everyTicketKept =
    true // TODO

  invariant noTicketTwice = s.waiting.intersect(s.served) == Set()
  observation servedAgain = s.total > Tickets.size()   // more serves than tickets
}
