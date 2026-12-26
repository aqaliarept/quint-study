// Exercise 1.2: three mistakes everybody makes once.
// Use `quint typecheck exercises/01/repair.qnt` and fix one error at a time.
// The intended behaviour is the same as in 1.1. Run: ./check 1.2
module repair {
  type Phase = Idle | Busy | Created

  var phase: Phase
  var created: int

  action init = all {
    phase' = Idle,
    created' = 0,
  }

  action serviceReserves = all {
    phase == Idle,
    phase' = Busy,
//S
    created' = created,
//T
//E
  }

//S
  action providerCreates = all {
    phase == Busy,
    phase' = Created,
    created' = created + 1,
  }
//T
  action providerCreates = all {
    phase = Busy,
    phase' = Created,
    created' = created + 1,
  }
//E

//S
  action step = any { serviceReserves, providerCreates }
//T
  action step = serviceReserves or providerCreates
//E
}
