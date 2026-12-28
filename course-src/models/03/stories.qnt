// Exercise 3.2: turn sentences into observations.
// This is the repaired protocol from lesson 2. Run: ./check 3.2
module stories {
  type Phase = Idle | Busy | Unknown | Created

  var phase: Phase
  var waiting: bool
  var created: int

  action init = all {
    phase' = Idle,
    waiting' = false,
    created' = 0,
  }
  action serviceReserves = all {
    phase == Idle,
    phase' = Busy,
    waiting' = true,
    created' = created,
  }
  action providerCreates = all {
    phase == Busy,
    waiting,
    phase' = Created,
    waiting' = false,
    created' = created + 1,
  }
  action providerCreatesReplyLost = all {
    phase == Busy,
    waiting,
    phase' = phase,
    waiting' = false,
    created' = created + 1,
  }
  action timeoutFires = all {
    phase == Busy,
    phase' = Unknown,
    waiting' = false,
    created' = created,
  }
  action step = any {
    serviceReserves,
    providerCreates,
    providerCreatesReplyLost,
    timeoutFires,
  }

  invariant noDuplicateResource = created <= 1

  // "The resource exists, but a service instance gave up waiting before it learned the outcome."
//S
  observation orphan = phase == Unknown and created == 1
//T
//~  observation orphan = false // TODO
//E

  // "A service instance gave up, and nothing was ever created."
//S
  observation gaveUpEmpty = phase == Unknown and created == 0
//T
//~  observation gaveUpEmpty = false // TODO
//E

  // "The resource exists, while the resource record is still Busy: no service instance has read the reply or given up."
//S
  observation createdWhileBusy = phase == Busy and created == 1
//T
//~  observation createdWhileBusy = false // TODO
//E
}
