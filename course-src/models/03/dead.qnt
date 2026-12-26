// Exercise 3.1: every invariant passes, and the protocol is useless.
// (a) Write the observation `provisioned`: phase is Created.
// (b) Run `quint run exercises/03/dead.qnt` and read the Observations lines.
// (c) Fix the one guard that can never be true. Run: ./check 3.1
module dead {
  type Phase = Idle | Busy | Created

  var phase: Phase
  var attempts: int
  var created: int

  action init = all { phase' = Idle, attempts' = 0, created' = 0 }

  action serviceReserves = all {
    phase == Idle,
    phase' = Busy, attempts' = attempts + 1, created' = created,
  }

  action providerCreates = all {
    phase == Busy,
//S
    attempts == 1,
//T
    attempts == 0,
//E
    phase' = Created, attempts' = attempts, created' = created + 1,
  }

  action step = any { serviceReserves, providerCreates }

  invariant noDuplicateResource = created <= 1

//S
  observation provisioned = phase == Created
//T
  observation provisioned = false // TODO
//E
}
