// The model under test for exercise 4.1. Read it; do not edit it.
module request {
  type Phase = Idle | Busy | Unknown | Created

  var phase: Phase
  var inFlight: bool   // a request was sent and may still take effect
  var replied: bool    // the provider's success reply is on its way to a service instance
  var created: int     // the provider: never used in a guard

  action init = all {
    phase' = Idle,
    inFlight' = false,
    replied' = false,
    created' = 0,
  }

  action serviceReserves = all {
    phase == Idle,
    phase' = Busy,
    inFlight' = true,
    replied' = replied,
    created' = created,
  }

  action timeoutFires = all {
    phase == Busy,
    phase' = Unknown,
    inFlight' = inFlight,
    replied' = replied,
    created' = created,
  }

  // Slow providers exist: this can happen after the timeout.
  action providerCreates = all {
    inFlight,
    phase' = phase,
    inFlight' = false,
    replied' = true,
    created' = created + 1,
  }

  action serviceReadsSuccess = all {
    phase == Busy or phase == Unknown,
    replied,
    phase' = Created,
    inFlight' = inFlight,
    replied' = false,
    created' = created,
  }

  action step = any {
    serviceReserves,
    timeoutFires,
    providerCreates,
    serviceReadsSuccess,
  }

  invariant noDuplicateResource = created <= 1
}
