// Exercise 2.4: the service records the phase in the database before the call.
// Replace each TODO. Run: ./check 2.4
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
//S
    phase == Idle,
    phase' = Busy,
    created' = created,
//T
    false,              // TODO: replace with the guard
    phase' = phase,     // TODO: next phase
    created' = created,
//E
  }

  // Allowed only when phase is Busy. One more resource exists; phase is Created.
  action providerCreates = all {
//S
    phase == Busy,
    phase' = Created,
    created' = created + 1,
//T
    false,              // TODO
    phase' = phase,     // TODO
    created' = created, // TODO
//E
  }

  action step = any { serviceReserves, providerCreates }

  // The resource is never created twice.
//S
  invariant noDuplicateResource = created <= 1
//T
  invariant noDuplicateResource = true   // TODO
//E
}
