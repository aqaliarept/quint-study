// Exercises 19.1 and 19.2: assemble the whole protocol. Exercise 19.3 is in monitor.qnt.
// Work from memory where you can. Run: ./check 19.1  then  ./check 19.2
module protocol {
  pure val Pods = Set(1, 2)
  pure val Tokens = Set(1, 2, 3)
  pure val MaxEpoch = 3

  type Phase = Idle | Busy | Unknown | Created
  type State = {
    // leadership
    leaseOwner: int, epoch: int, localEpoch: int -> int,
    // database row
    phase: Phase, counter: int, active: int,
    // requests and replies, by token
    ready: Set[int], inFlight: Set[int], ok: Set[int], failed: Set[int],
    // the outside world: no action may use this in a guard
    created: int,
  }
  var s: State

  // The initial state, as a value. The monitor in monitor.qnt uses it too.
  pure val initial: State = {
    leaseOwner: 0, epoch: 0, localEpoch: Pods.mapBy(_ => 0),
    phase: Idle, counter: 0, active: 0,
    ready: Set(), inFlight: Set(), ok: Set(), failed: Set(), created: 0
  }

  action init = s' = initial

  action elect(p) = all {
    s.leaseOwner == 0, s.epoch < MaxEpoch,
    s' = { ...s, leaseOwner: p, epoch: s.epoch + 1, localEpoch: s.localEpoch.set(p, s.epoch + 1) },
  }
  action expire = all { s.leaseOwner != 0, s' = { ...s, leaseOwner: 0 } }

  // ONE database transaction: fence by epoch, require Idle, bump the counter,
  // remember the active token, persist Busy, hand out the token (into `ready`).
  // Also keep s.counter < Tokens.size() so the model stays finite.
  action reserve(p) = all {
//S
    s.localEpoch.get(p) > 0,
    s.localEpoch.get(p) == s.epoch,
    s.phase == Idle,
    s.counter < Tokens.size(),
    s' = { ...s, counter: s.counter + 1, active: s.counter + 1, phase: Busy,
           ready: s.ready.union(Set(s.counter + 1)) },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }

  // Should this check the epoch? Can a real process check and send atomically?
  action send(t) = all {
//S
    s.ready.contains(t),
    s' = { ...s, ready: s.ready.exclude(Set(t)), inFlight: s.inFlight.union(Set(t)) },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }

  action apiCreate(t) = all {
    s.inFlight.contains(t),
    s' = { ...s, inFlight: s.inFlight.exclude(Set(t)), ok: s.ok.union(Set(t)), created: s.created + 1 },
  }
  action apiReject(t) = all {
    s.inFlight.contains(t),
    s' = { ...s, inFlight: s.inFlight.exclude(Set(t)), failed: s.failed.union(Set(t)) },
  }

  // Only the active token counts. A late reply is welcome in Unknown too.
  action confirmSuccess(t) = all {
//S
    t == s.active, s.ok.contains(t), s.phase.in(Set(Busy, Unknown)),
    s' = { ...s, phase: Created, active: 0, ok: s.ok.exclude(Set(t)) },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }
  action confirmFailure(t) = all {
//S
    t == s.active, s.failed.contains(t), s.phase.in(Set(Busy, Unknown)),
    s' = { ...s, phase: Idle, active: 0, failed: s.failed.exclude(Set(t)) },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }

  action loseGrant(t) = all {
    s.ready.contains(t), s' = { ...s, ready: s.ready.exclude(Set(t)) },
  }
  action loseReply(t) = all {
    s.ok.contains(t) or s.failed.contains(t),
    s' = { ...s, ok: s.ok.exclude(Set(t)), failed: s.failed.exclude(Set(t)) },
  }
  action timeout = all {
//S
    s.phase == Busy, s' = { ...s, phase: Unknown },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }

  action step = {
    nondet p = Pods.oneOf()
    nondet t = Tokens.oneOf()
    any {
      elect(p), expire, reserve(p), send(t), apiCreate(t), apiReject(t),
      confirmSuccess(t), confirmFailure(t), loseGrant(t), loseReply(t), timeout,
      s' = s,
    }
  }

  invariant noDuplicateResource = s.created <= 1
  observation provisioned = s.phase == Created   // the work can be done

  // 19.2 (a): resources that exist, plus tokens and requests that could still
  // create one, are together at most 1.
//S
  invariant effectBudget = s.created + s.ready.size() + s.inFlight.size() <= 1
//T
  invariant effectBudget = true // TODO
//E

  // 19.2 (b): a new leader is active while an older pod's operation is Unknown.
//S
  observation blockedAfterFailover = and {
    Pods.exists(p => s.localEpoch.get(p) > 0 and s.localEpoch.get(p) < s.epoch),
    s.phase == Unknown,
  }
//T
  observation blockedAfterFailover = false // TODO
//E

  // 19.2 (c): the tempting bug. From Unknown, go back to Idle with active 0.
  action unsafeReset = all {
//S
    s.phase == Unknown, s' = { ...s, phase: Idle, active: 0 },
//T
    false, s' = { ...s, counter: s.counter }, // TODO
//E
  }
  action unsafeStep = any { step, unsafeReset }
}
