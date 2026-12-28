// Exercise 22.1: what can we promise about the future? Run: ./check 22.1
module liveness {
  type Phase = Idle | Busy | Unknown | Created
  var phase: Phase

  action init = phase' = Idle
  action serviceReserves = all {
    phase == Idle,
    phase' = Busy,
  }
  action serviceReadsSuccess = all {
    phase.in(Set(Busy, Unknown)),
    phase' = Created,
  }
  action timeoutFires = all {
    phase == Busy,
    phase' = Unknown,
  }
  action stutter = phase' = phase
  // A timer of the service that resets the resource record from Unknown to Idle.
  action timerResets = all {
    phase == Unknown,
    phase' = Idle,
  }

  // `progress` is what the service instances do on their own: reserve, and let their timer fire.
  action progress = any {
    serviceReserves,
    timeoutFires,
  }
  action step = any {
    serviceReserves,
    serviceReadsSuccess,
    timeoutFires,
    stutter,
  }
  // Step 4 of exercise 22.1: the same model with the timer, which is also a step of the service.
  action withTimer = any {
    progress,
    timerResets,
  }
  action timerStep = any {
    step,
    timerResets,
  }

  // Given: the same goal without any fairness assumption.
  temporal noAssumptions = eventually(phase == Created or phase == Unknown)

  // (a) Assuming weak fairness of `progress`, the resource record eventually reaches Created or
  //     Unknown. Pattern: A.weakFair(phase) implies eventually(...)
  temporal settles = progress.weakFair(phase) implies eventually(phase == Created or phase == Unknown)

  // (b) The promise the business wants: same assumption, eventually Created.
  temporal hopeful = progress.weakFair(phase) implies eventually(phase == Created)

  // (c) Safety as a temporal formula: once Created, always Created.
  //     Pattern: always(p implies always(p))
  temporal createdIsFinal = always(phase == Created implies always(phase == Created))

  // Given, for step 4: the goal of (b), with weak fairness of the timer as well.
  temporal hopefulWithTimer = withTimer.weakFair(phase) implies eventually(phase == Created)
}
