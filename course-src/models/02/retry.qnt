// Exercises 2.1 and 2.2: "on timeout, just try again".
// Run: ./check 2.1   then   ./check 2.2
module retry {
  type Phase = Idle | Busy | Unknown | Created

  var phase: Phase    // the resource record in the database
  var waiting: bool   // is a request still on its way to the provider?
  var created: int    // the provider

  action init = all { phase' = Idle, waiting' = false, created' = 0 }

  action serviceReserves = all {
    phase == Idle,
    phase' = Busy, waiting' = true, created' = created,
  }

  // The provider creates the resource, and its reply reaches a service instance.
  action providerCreates = all {
    phase == Busy, waiting,
    phase' = Created, waiting' = false, created' = created + 1,
  }

  // The provider creates the resource, but the reply never arrives.
  action providerCreatesReplyLost = all {
    phase == Busy, waiting,
    phase' = phase, waiting' = false, created' = created + 1,
  }

  // 2.2: fix this action. Timeouts must still happen, so do not delete it.
  action timeoutFires = all {
    phase == Busy,
//S
    phase' = Unknown,
//T
    phase' = Idle,
//E
    waiting' = false, created' = created,
  }

  action step = any { serviceReserves, providerCreates, providerCreatesReplyLost, timeoutFires }

  // 2.1: the provider must never hold two resources.
//S
  invariant noDuplicateResource = created <= 1
//T
  invariant noDuplicateResource = true // TODO
//E
}
