// Exercise 1.3: extend a protocol yourself.
// Write an action named `serviceDestroys`: allowed only when phase is Created, it
// removes the resource (created goes down by one) and returns phase to Idle.
// Then add it to `step`. Run: ./check 1.3
module destroy_ex {
  type Phase = Idle | Busy | Created

  var phase: Phase
  var created: int

  action init = all { phase' = Idle, created' = 0 }

  action serviceReserves = all { phase == Idle, phase' = Busy, created' = created }

  action providerCreates = all { phase == Busy, phase' = Created, created' = created + 1 }

//S
  action serviceDestroys = all { phase == Created, phase' = Idle, created' = created - 1 }

  action step = any { serviceReserves, providerCreates, serviceDestroys }
//T
  // TODO: action serviceDestroys

  action step = any { serviceReserves, providerCreates }
//E
}
