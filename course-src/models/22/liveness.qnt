// Exercise 22.1: what can we promise about the future? Run: ./check 22.1
module liveness {
  type Phase = Idle | Busy | Unknown | Created
  var phase: Phase

  action init = phase' = Idle
  action serviceReserves = all { phase == Idle, phase' = Busy }
  action serviceReadsSuccess = all { phase.in(Set(Busy, Unknown)), phase' = Created }
  action timeoutFires = all { phase == Busy, phase' = Unknown }
  action stutter = phase' = phase

  // `progress` is what the service instances do on their own: reserve, and let their timer fire.
  action progress = any { serviceReserves, timeoutFires }
  action step = any { serviceReserves, serviceReadsSuccess, timeoutFires, stutter }

  // Given: the same goal without any fairness assumption.
  temporal noAssumptions = eventually(phase == Created or phase == Unknown)

  // (a) Assuming weak fairness of `progress`, the resource record eventually reaches Created or
  //     Unknown. Pattern: A.weakFair(phase) implies eventually(...)
//S
  temporal settles = progress.weakFair(phase) implies eventually(phase == Created or phase == Unknown)
//T
  temporal settles = eventually(phase == Idle) // TODO
//E

  // (b) The promise the business wants: same assumption, eventually Created.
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
