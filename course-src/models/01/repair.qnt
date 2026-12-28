// Exercise 1.2: three mistakes everybody makes once.
// Use `quint typecheck exercises/01/repair.qnt` and fix one error at a time.
// The intended behaviour: the lock from the lesson, which counts its acquisitions. Run: ./check 1.2
module repair {
  type Phase = Free | Held

  var phase: Phase
  var uses: int

  action init = all {
    phase' = Free,
    uses' = 0,
  }

  action acquire = all {
//S
    phase == Free,
//T
//~    phase = Free,
//E
    phase' = Held,
    uses' = uses + 1,
  }

  action release = all {
    phase == Held,
    phase' = Free,
//S
    uses' = uses,
//T
//E
  }

//S
  action step = any {
    acquire,
    release,
  }
//T
//~  action step = acquire or release
//E
}
