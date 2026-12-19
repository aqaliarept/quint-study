// Exercise 2.3: one invariant, three mutants.
// `step` is correct. Each mutant step adds one bug. Write `honest` so that it
// holds for `step` and is violated by every mutant. Do not edit the actions.
// Hint: relate `created` to `phase`. `p implies q` is useful. Run: ./check 2.3
module mutants {
  type Phase = Idle | Busy | Created

  var phase: Phase
  var created: int

  action init = all { phase' = Idle, created' = 0 }
  action reserve = all { phase == Idle, phase' = Busy, created' = created }
  action create = all { phase == Busy, phase' = Created, created' = created + 1 }
  action step = any { reserve, create }

  // A: claims success although nothing was created
  action lie = all { phase == Busy, phase' = Created, created' = created }
  action mutantA = any { step, lie }

  // B: creates before the intent was saved
  action early = all { phase == Idle, phase' = Idle, created' = created + 1 }
  action mutantB = any { step, early }

  // C: creates again after success
  action again = all { phase == Created, created < 3, phase' = Created, created' = created + 1 }
  action mutantC = any { step, again }

  invariant honest = and {
    phase == Created implies created == 1,
    phase != Created implies created == 0,
  }
}
