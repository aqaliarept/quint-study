// Exercise 3.2: turn sentences into observations.
// This is the repaired protocol from lesson 2. Run: ./check 3.2
module stories {
  type Phase = Idle | Busy | Unknown | Created

  var phase: Phase
  var waiting: bool
  var created: int

  action init = all { phase' = Idle, waiting' = false, created' = 0 }
  action serviceReserves = all { phase == Idle, phase' = Busy, waiting' = true, created' = created }
  action providerCreates = all { phase == Busy, waiting, phase' = Created, waiting' = false, created' = created + 1 }
  action providerCreatesReplyLost = all { phase == Busy, waiting, phase' = phase, waiting' = false, created' = created + 1 }
  action timeoutFires = all { phase == Busy, phase' = Unknown, waiting' = false, created' = created }
  action step = any { serviceReserves, providerCreates, providerCreatesReplyLost, timeoutFires }

  invariant noDuplicateResource = created <= 1

  // "The resource exists, but the resource record does not record the outcome."
  observation orphan = phase == Unknown and created == 1

  // "A service instance gave up, and nothing was ever created."
  observation gaveUpEmpty = phase == Unknown and created == 0

  // "The resource exists while the resource record is still Busy and a service instance waits for the reply."
  observation createdWhileBusy = phase == Busy and created == 1
}
