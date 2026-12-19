// Exercise 5.2: the bug that a convenient model hides.
// `callApi` sends, creates and confirms in ONE step, and the invariant passes.
// 1. Run `quint run exercises/05/atomic.qnt`: no violation.
// 2. Split callApi into send(t), apiCreate(t), confirm(t) and put all three in
//    `step` instead of callApi. Leave the other actions alone.
// 3. Run again and read the counterexample. Run: ./check 5.2
module atomic {
  type Phase = Idle | Busy | Created
  type State = {
    phase: Phase, counter: int,
    ready: Set[int], inFlight: Set[int], ok: Set[int],
    created: int,
  }
  var s: State

  pure val Tokens = 1.to(2)

  action init = s' = {
    phase: Idle, counter: 0, ready: Set(), inFlight: Set(), ok: Set(), created: 0
  }

  action reserve = all {
    s.phase == Idle, s.counter < 2,
    s' = { ...s, phase: Busy, counter: s.counter + 1, ready: Set(s.counter + 1) },
  }

  // Looks careful: every request not sent yet is cancelled before unlocking.
  action timeoutAndReset = all {
    s.phase == Busy,
    s' = { ...s, phase: Idle, ready: Set() },
  }

  action callApi(t) = all {
    s.phase == Busy, s.ready.contains(t),
    s' = { ...s, phase: Created, ready: Set(), created: s.created + 1 },
  }

  action step = {
    nondet t = Tokens.oneOf()
    any { reserve, timeoutAndReset, callApi(t) }
  }

  invariant noDuplicateResource = s.created <= 1
}
