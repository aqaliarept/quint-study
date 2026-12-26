// Exercise 22.1: what can we promise about the future? Run: ./check 22.1
module liveness {
  type Phase = Idle | Busy | Unknown | Created
  var phase: Phase

  action init = phase' = Idle
  action reserve = all { phase == Idle, phase' = Busy }
  action confirm = all { phase.in(Set(Busy, Unknown)), phase' = Created }
  action timeout = all { phase == Busy, phase' = Unknown }
  action stay = phase' = phase

  // After a timeout the confirmation may never come, so `confirm` is not
  // something the model may assume. `progress` is what the service instances do on their own.
  action progress = any { reserve, timeout }
  action step = any { reserve, confirm, timeout, stay }

  // Given: too strong even without faults, because nobody is forced to move.
  temporal noAssumptions = eventually(phase == Created or phase == Unknown)

  // (a) Assuming weak fairness of `progress`, the resource record eventually reaches Created or
  //     Unknown. Pattern: A.weakFair(phase) implies eventually(...)
//S
  temporal settles = progress.weakFair(phase) implies eventually(phase == Created or phase == Unknown)
//T
  temporal settles = eventually(phase == Idle) // TODO
//E

  // (b) The promise the business wants: same assumption, eventually Created.
  //     TLC must refute it.
//S
  temporal hopeful = progress.weakFair(phase) implies eventually(phase == Created)
//T
  temporal hopeful = eventually(phase == Idle) // TODO
//E

  // (c) Safety as a temporal formula: once Created, always Created.
  //     Pattern: always(p implies always(p))
//S
  temporal createdIsFinal = always(phase == Created implies always(phase == Created))
//T
  temporal createdIsFinal = eventually(phase == Idle) // TODO
//E
}
