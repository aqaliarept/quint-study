// Exercises 23.1 and 23.2: an API with idempotency keys.
// Like EC2's ClientToken: the provider remembers keys and creates one resource
// per distinct key. Now Unknown may be retried automatically.
// 23.1: write serviceRetries. 23.2: choose the key fields.
// Run: ./check 23.1   then   ./check 23.2
module idempotent {
  type Phase = Idle | Busy | Unknown | Created
  type Key = {
    operation: str,
    epoch: int,
    attempt: int,
  }

  // the resource record and the leader epoch
  var database: {
    phase: Phase,
    epoch: int,
    attempt: int,
  }
  var network: { inFlight: Set[Key] }     // a key may be re-sent, so this is a set of keys
  var provider: { resources: Set[Key] }   // one resource per distinct key

  // 23.2: which of these fields belong in the key? Put 0 in a field that you leave out.
  pure def keyFor(operation: str, epoch: int, attempt: int): Key =
//S
    { operation: operation, epoch: 0, attempt: 0 }
//T
//~    { operation: operation, epoch: epoch, attempt: attempt }
//E

  val key = keyFor("create-cluster-123", database.epoch, database.attempt)

  action init = all {
    database' = {
      phase: Idle,
      epoch: 1,
      attempt: 0,
    },
    network' = { inFlight: Set() },
    provider' = { resources: Set() },
  }

  // A new leader takes over and raises the epoch.
  action leaderChanges = all {
    database.epoch < 3,
    database' = {
      ...database,
      epoch: database.epoch + 1,
    },
    network' = network,
    provider' = provider,
  }

  action serviceSends = all {
    database.phase == Idle,
    database' = {
      ...database,
      phase: Busy,
      attempt: 1,
    },
    network' = { inFlight: Set(keyFor("create-cluster-123", database.epoch, 1)) },
    provider' = provider,
  }

  // The provider handles a key. Adding an existing key to a set changes nothing:
  // that IS the idempotency contract. The request may also be duplicated on the
  // network, so the key stays in flight.
  action providerCreates(k) = all {
    network.inFlight.contains(k),
    database' = database,
    network' = network,
    provider' = { resources: provider.resources.union(Set(k)) },
  }

  action timeoutFires = all {
    database.phase == Busy,
    database' = {
      ...database,
      phase: Unknown,
    },
    network' = network,
    provider' = provider,
  }

  // 23.1: a service instance does not know the outcome, so it sends the request again
  // with the key that keyFor gives for this new attempt. The model allows at
  // most 3 attempts.
  action serviceRetries = all {
//S
    database.phase == Unknown,
    database.attempt < 3,
    database' = {
      ...database,
      phase: Busy,
      attempt: database.attempt + 1,
    },
    network' = { inFlight: network.inFlight.union(Set(keyFor("create-cluster-123", database.epoch, database.attempt + 1))) },
    provider' = provider,
//T
//~    false, // TODO
//~    database' = database,
//~    network' = network,
//~    provider' = provider,
//E
  }

  // As in lesson 19, a late success is accepted in Unknown as well as in Busy.
  action serviceReadsSuccess = all {
    database.phase.in(Set(Busy, Unknown)),
    provider.resources.contains(key),
    database' = {
      ...database,
      phase: Created,
    },
    network' = network,
    provider' = provider,
  }

  action step = any {
    leaderChanges,
    serviceSends,
    timeoutFires,
    serviceRetries,
    serviceReadsSuccess,
    all {
      network.inFlight != Set(),
      { nondet k = network.inFlight.oneOf() providerCreates(k) },
    },
    all {
      database' = database,
      network' = network,
      provider' = provider,
    },
  }

  invariant noDuplicateResource = provider.resources.size() <= 1
  observation recovered = database.phase == Created and database.attempt > 1
}
