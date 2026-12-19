// Exercise 1.3: extend a protocol yourself.
// Write an action named `destroy`: allowed only when phase is Created, it
// removes the resource (created goes down by one) and returns phase to Idle.
// Then add it to `step`. Run: ./check 1.3
module destroy_ex {
  type Phase = Idle | Busy | Created

  var phase: Phase
  var created: int

  action init = all { phase' = Idle, created' = 0 }

  action reserve = all { phase == Idle, phase' = Busy, created' = created }

  action create = all { phase == Busy, phase' = Created, created' = created + 1 }

//S
  action destroy = all { phase == Created, phase' = Idle, created' = created - 1 }

  action step = any { reserve, create, destroy }
//T
  // TODO: action destroy

  action step = any { reserve, create }
//E
}
