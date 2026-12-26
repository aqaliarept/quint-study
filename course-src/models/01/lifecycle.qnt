// Exercise 1.1: the smallest provisioning protocol.
// Replace each TODO. Run: ./check 1.1
module lifecycle {
  type Phase = Idle | Busy | Created

  var phase: Phase    // what our database says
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
}
