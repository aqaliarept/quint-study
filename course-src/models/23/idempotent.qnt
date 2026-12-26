// Exercises 23.1 and 23.2: an API with idempotency keys.
// Like EC2's ClientToken: the provider remembers keys and creates one resource
// per distinct key. Now Unknown may be retried automatically.
// Run: ./check 23.1   then   ./check 23.2
module idempotent {
  type Phase = Idle | Busy | Unknown | Created
  type Key = { operation: str, epoch: int, attempt: int }
  type State = {
    phase: Phase, epoch: int, attempt: int,
    inFlight: Set[Key],      // a key may be re-sent, so this is a set of keys
    resources: Set[Key],     // the provider: one resource per distinct key
  }
  var s: State

  // 23.1: which of these may the key depend on? Put 0 in the fields that must
  // NOT influence it. Everything that stays changes the key between retries.
  pure def keyFor(operation: str, epoch: int, attempt: int): Key =
//S
    { operation: operation, epoch: 0, attempt: 0 }
//T
    { operation: operation, epoch: epoch, attempt: attempt }
//E

  val key = keyFor("create-cluster-123", s.epoch, s.attempt)

  action init = s' = { phase: Idle, epoch: 1, attempt: 0, inFlight: Set(), resources: Set() }

  action failover = all { s.epoch < 3, s' = { ...s, epoch: s.epoch + 1 } }

  action send = all {
    s.phase == Idle,
    s' = { ...s, phase: Busy, attempt: 1,
           inFlight: Set(keyFor("create-cluster-123", s.epoch, 1)) },
  }

  // The provider handles a key. Adding an existing key to a set changes nothing:
  // that IS the idempotency contract. The request may also be duplicated on the
  // network, so the key stays in flight.
  action apiCreate(k) = all {
    s.inFlight.contains(k),
    s' = { ...s, resources: s.resources.union(Set(k)) },
  }

  action timeout = all { s.phase == Busy, s' = { ...s, phase: Unknown } }

  // 23.2: a service instance does not know the outcome, so it sends the request again
  // with the key that keyFor gives for this new attempt. The model allows at
  // most 3 attempts.
  action retry = all {
//S
    s.phase == Unknown, s.attempt < 3,
    s' = { ...s, phase: Busy, attempt: s.attempt + 1,
           inFlight: s.inFlight.union(Set(keyFor("create-cluster-123", s.epoch, s.attempt + 1))) },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action confirm = all {
    s.phase == Busy, s.resources.contains(key),
    s' = { ...s, phase: Created },
  }

  action step = any {
    failover, send, timeout, retry, confirm,
    all { s.inFlight != Set(), { nondet k = s.inFlight.oneOf() apiCreate(k) } },
    s' = s,
  }

  invariant noDuplicateResource = s.resources.size() <= 1
  observation recovered = s.phase == Created and s.attempt > 1
}
