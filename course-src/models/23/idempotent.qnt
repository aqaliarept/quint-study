// Exercises 23.1 and 23.2: an API with idempotency keys.
// Like EC2's ClientToken: the provider remembers keys and creates one resource
// per distinct key. Now Unknown may be retried automatically.
// Run: ./check 23.1   then   ./check 23.2
module idempotent {
  type Phase = Idle | Busy | Unknown | Created
  type Key = { operation: str, epoch: int, attempt: int }

  // One field for each part of the system.
  type State = {
    database: { phase: Phase, epoch: int, attempt: int },   // the resource record and the leader epoch
    network: { inFlight: Set[Key] },     // a key may be re-sent, so this is a set of keys
    provider: { resources: Set[Key] },   // one resource per distinct key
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

  val key = keyFor("create-cluster-123", s.database.epoch, s.database.attempt)

  action init = s' = {
    database: { phase: Idle, epoch: 1, attempt: 0 },
    network: { inFlight: Set() },
    provider: { resources: Set() },
  }

  // A new leader takes over and raises the epoch.
  action leaderChanges = all {
    s.database.epoch < 3,
    s' = { ...s, database: { ...s.database, epoch: s.database.epoch + 1 } },
  }

  action serviceSends = all {
    s.database.phase == Idle,
    s' = { ...s,
      database: { ...s.database, phase: Busy, attempt: 1 },
      network: { inFlight: Set(keyFor("create-cluster-123", s.database.epoch, 1)) },
    },
  }

  // The provider handles a key. Adding an existing key to a set changes nothing:
  // that IS the idempotency contract. The request may also be duplicated on the
  // network, so the key stays in flight.
  action providerCreates(k) = all {
    s.network.inFlight.contains(k),
    s' = { ...s, provider: { resources: s.provider.resources.union(Set(k)) } },
  }

  action timeoutFires = all {
    s.database.phase == Busy,
    s' = { ...s, database: { ...s.database, phase: Unknown } },
  }

  // 23.2: a service instance does not know the outcome, so it sends the request again
  // with the key that keyFor gives for this new attempt. The model allows at
  // most 3 attempts.
  action serviceRetries = all {
//S
    s.database.phase == Unknown, s.database.attempt < 3,
    s' = { ...s,
      database: { ...s.database, phase: Busy, attempt: s.database.attempt + 1 },
      network: { inFlight: s.network.inFlight.union(Set(keyFor("create-cluster-123", s.database.epoch, s.database.attempt + 1))) },
    },
//T
    false, s' = { ...s }, // TODO
//E
  }

  action serviceReadsSuccess = all {
    s.database.phase == Busy, s.provider.resources.contains(key),
    s' = { ...s, database: { ...s.database, phase: Created } },
  }

  action step = any {
    leaderChanges, serviceSends, timeoutFires, serviceRetries, serviceReadsSuccess,
    all { s.network.inFlight != Set(), { nondet k = s.network.inFlight.oneOf() providerCreates(k) } },
    s' = s,
  }

  invariant noDuplicateResource = s.provider.resources.size() <= 1
  observation recovered = s.database.phase == Created and s.database.attempt > 1
}
