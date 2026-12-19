// Exercise 2.3: one invariant, three mutants.
// `step` is correct. Each mutant step adds one bug. Write `honest` so that it
// holds for `step` and is violated by every mutant. Do not edit the actions.
// Hint: relate `created` to `phase`. `p implies q` is useful. Run: ./check 2.3
module mutants {
  type Phase = Idle | Busy | Created | Failed

  var phase: Phase
  var created: int

  action init = all { phase' = Idle, created' = 0 }
  action reserve = all { phase == Idle, phase' = Busy, created' = created }
  action create = all { phase == Busy, phase' = Created, created' = created + 1 }
  // The provider refuses the request. Nothing is created.
  action reject = all { phase == Busy, phase' = Failed, created' = created }
  action step = any { reserve, create, reject }

  // A: claims success although nothing was created
  action lie = all { phase == Busy, phase' = Created, created' = created }
  action mutantA = any { step, lie }

  // B: records a failure although the provider created the resource
  action fakeFail = all { phase == Busy, phase' = Failed, created' = created + 1 }
  action mutantB = any { step, fakeFail }

  // C: creates again after success
  action again = all { phase == Created, created < 3, phase' = Created, created' = created + 1 }
  action mutantC = any { step, again }

//S
  invariant honest = and {
    phase == Created implies created == 1,
    phase != Created implies created == 0,
  }
//T
  invariant honest = created >= 0 // TODO
//E
}
