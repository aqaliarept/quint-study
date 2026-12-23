// Exercises 7.1 and 7.2: faults are ordinary actions.
// Run: ./check 7.1   then   ./check 7.2
module faults {
  type Phase = Idle | Busy | Unknown | Created
  type State = {
    phase: Phase, counter: int, active: int,
    ready: Set[int], inFlight: Set[int], ok: Set[int], failed: Set[int],
    created: int,
  }
  var s: State

  pure val Tokens = 1.to(3)

  action init = s' = {
    phase: Idle, counter: 0, active: 0,
    ready: Set(), inFlight: Set(), ok: Set(), failed: Set(), created: 0
  }

  action reserve = all {
    s.phase == Idle, s.counter < 3,
    s' = { ...s, phase: Busy, counter: s.counter + 1, active: s.counter + 1,
           ready: s.ready.union(Set(s.counter + 1)) },
  }
  action send(t) = all {
    s.ready.contains(t),
    s' = { ...s, ready: s.ready.exclude(Set(t)), inFlight: s.inFlight.union(Set(t)) },
  }
  action apiCreate(t) = all {
    s.inFlight.contains(t),
    s' = { ...s, inFlight: s.inFlight.exclude(Set(t)), ok: s.ok.union(Set(t)), created: s.created + 1 },
  }
  action confirmSuccess(t) = all {
    t == s.active, s.ok.contains(t), s.phase.in(Set(Busy, Unknown)),
    s' = { ...s, phase: Created, active: 0, ok: s.ok.exclude(Set(t)) },
  }

  // --- 7.1: three faults ---

  // The process crashes after the DB commit and before sending:
  // the ready token disappears. Nothing else changes.
  action loseGrant(t) = all {
//S
    s.ready.contains(t),
    s' = { ...s, ready: s.ready.exclude(Set(t)) },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }

  // The HTTP reply is lost: t disappears from `ok` or from `failed`.
  action loseReply(t) = all {
//S
    s.ok.contains(t) or s.failed.contains(t),
    s' = { ...s, ok: s.ok.exclude(Set(t)), failed: s.failed.exclude(Set(t)) },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }

  // We stop waiting. Busy becomes Unknown. Nothing else changes.
  action timeout = all {
//S
    s.phase == Busy,
    s' = { ...s, phase: Unknown },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }

  // --- 7.2: definitive failure, the only safe road back to Idle ---

  // The provider refuses request t for good: inFlight -> failed, nothing created.
  action apiReject(t) = all {
//S
    s.inFlight.contains(t),
    s' = { ...s, inFlight: s.inFlight.exclude(Set(t)), failed: s.failed.union(Set(t)) },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }

  // We learn that the ACTIVE request was refused, while Busy or Unknown.
  // Back to Idle, active is 0, t leaves `failed`.
  action confirmFailure(t) = all {
//S
    t == s.active, s.failed.contains(t), s.phase.in(Set(Busy, Unknown)),
    s' = { ...s, phase: Idle, active: 0, failed: s.failed.exclude(Set(t)) },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }

  action step = {
    nondet t = Tokens.oneOf()
    any {
      reserve, send(t), apiCreate(t), apiReject(t),
      confirmSuccess(t), confirmFailure(t),
      loseGrant(t), loseReply(t), timeout,
    }
  }

  invariant noDuplicateResource = s.created <= 1
  // The row waits for a request exactly when it holds the request's token.
  invariant activeMeansWaiting = (s.active != 0) iff s.phase.in(Set(Busy, Unknown))
  observation provisioned = s.phase == Created   // the work can be done
}
