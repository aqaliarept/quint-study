// Exercises 2.4 and 2.5: "if the create request times out, retry it".
// Run: ./check 2.4   then   ./check 2.5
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

  // The timer of the service instance fires: no reply arrived in time.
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

  // 2.4: the provider must never hold two resources.
//S
  invariant noDuplicateResource = created <= 1
//T
  invariant noDuplicateResource = true // TODO
//E
}
