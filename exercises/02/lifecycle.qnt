// Exercise 2.3: solution 3, the service keeps the phase in the database.
// Replace each TODO. Run: ./check 2.3
module lifecycle {
  type Phase = Idle | Busy | Created

  var phase: Phase    // the resource record in the database, which survives restarts
  var created: int    // how many resources really exist at the provider

  action init = all {
    phase' = Idle,
    created' = 0,
  }

  // Allowed only when phase is Idle. Moves to Busy. Creates nothing yet.
  action serviceReserves = all {
    false,              // TODO: replace with the guard
    phase' = phase,     // TODO: next phase
    created' = created,
  }

  // Allowed only when phase is Busy. One more resource exists; phase is Created.
  action providerCreates = all {
    false,              // TODO
    phase' = phase,     // TODO
    created' = created, // TODO
  }

  action step = any { serviceReserves, providerCreates }

  // The resource is never created twice.
  invariant noDuplicateResource = true   // TODO
}
