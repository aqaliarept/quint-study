// Exercise 3.1: does the model provision?
// (a) Write the observation `provisioned`: phase is Created.
// (b) Run `quint run` and `quint verify --observation=provisioned`, and read the results.
// (c) If `provisioned` is not reached, find the guard that is never true and fix it. Run: ./check 3.1
module provision {
  type Phase = Idle | Busy | Created

  var phase: Phase
  var attempts: int
  var created: int

  action init = all {
    phase' = Idle,
    attempts' = 0,
    created' = 0,
  }

  action serviceReserves = all {
    phase == Idle,
//S
    attempts == 0,
//T
//~    attempts == 1,
//E
    phase' = Busy,
    attempts' = attempts + 1,
    created' = created,
  }

  action providerCreates = all {
    phase == Busy,
    phase' = Created,
    attempts' = attempts,
    created' = created + 1,
  }

  action step = any {
    serviceReserves,
    providerCreates,
  }

  invariant noDuplicateResource = created <= 1

//S
  observation provisioned = phase == Created
//T
//~  observation provisioned = false // TODO
//E
}
