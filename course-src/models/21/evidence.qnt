// Exercise 21.1: releasing an Unknown resource record by hand.
// An operator looks at the provider: no resource there. Is it safe to unlock?
// 1. See what goes wrong: quint run exercises/21/evidence.qnt --step=naiveStep
// 2. Complete the two guards of the careful procedure. Run: ./check 21.1
module evidence {
  type Phase = Idle | Busy | Unknown | Created
  type State = {
    phase: Phase, attempts: int,
    ready: int,        // permissions held by a (possibly paused) service instance
    inFlight: int,     // requests the provider accepted but has not finished
    created: int,
    instanceGone: bool,     // evidence 1: the old service instance is confirmed dead
    apiQuiet: bool,    // evidence 2: the provider has nothing in progress
  }
  var s: State

  action init = s' = {
    phase: Idle, attempts: 0, ready: 0, inFlight: 0, created: 0, instanceGone: false, apiQuiet: false
  }

  action reserve = all {
    s.phase == Idle, s.attempts < 3,
    s' = { ...s, phase: Busy, attempts: s.attempts + 1, ready: s.ready + 1, instanceGone: false, apiQuiet: false },
  }
  action send = all { s.ready > 0, s' = { ...s, ready: s.ready - 1, inFlight: s.inFlight + 1 } }
  action apiCreate = all { s.inFlight > 0, s' = { ...s, inFlight: s.inFlight - 1, created: s.created + 1 } }
  action requestLost = all { s.inFlight > 0, s' = { ...s, inFlight: s.inFlight - 1 } }
  action timeout = all { s.phase == Busy, s' = { ...s, phase: Unknown } }

  // --- the operator. Looking at the provider (`created`, `inFlight`) is allowed
  //     here, because these steps ARE queries to the provider. ---

  action killInstance = all { s.phase == Unknown, s' = { ...s, ready: 0, instanceGone: true } }

  // (a) The provider's operation list is empty, so nothing is in progress.
  //     What must be established FIRST for this answer to stay true?
  action seeQuietApi = all {
    s.phase == Unknown, s.inFlight == 0,
//S
    s.instanceGone,
//T
    // TODO: one more guard
//E
    s' = { ...s, apiQuiet: true },
  }

  // The resource exists: adopt it.
  action adopt = all { s.phase == Unknown, s.created == 1, s' = { ...s, phase: Created } }

  // (b) The resource does not exist, and both pieces of evidence are in.
  action carefulReset = all {
    s.phase == Unknown, s.created == 0,
//S
    s.instanceGone, s.apiQuiet,
//T
    false, // TODO: replace
//E
    s' = { ...s, phase: Idle },
  }

  // "I looked, there is nothing there."
  action naiveReset = all { s.phase == Unknown, s.created == 0, s' = { ...s, phase: Idle } }

  action common = any { reserve, send, apiCreate, requestLost, timeout, adopt, s' = s }
  action step = any { common, killInstance, seeQuietApi, carefulReset }
  action naiveStep = any { common, naiveReset }

  invariant noDuplicateResource = s.created <= 1
  observation recovered = s.phase == Created and s.attempts > 1
}
