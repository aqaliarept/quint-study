// Exercise 24.1: idempotent, and still wrong.
// Two workers (service instances without a leader) read the desired state and apply it:
// "ensure version v".
// Applying the same version twice is harmless. Run the model to see what isn't,
// then add ONE guard to `workerApplies`. The provider compares versions atomically
// (like ETag / If-Match). Run: ./check 24.1
module desired {
  pure val Workers = Set(1, 2)

  // One field for each part of the system.
  type State = {
    database: { desired: int },       // version the user wants, grows with every edit
    workers: int -> { read: int },    // version each worker read last, 0 = none
    provider: {
      applied: int,                   // version at the provider
      newest: int,                    // history, for the invariant only: highest ever applied
    },
  }
  var s: State

  action init = s' = {
    database: { desired: 1 },
    workers: Workers.mapBy(_ => { read: 0 }),
    provider: { applied: 0, newest: 0 },
  }

  action userEdits = all {
    s.database.desired < 4,
    s' = { ...s, database: { desired: s.database.desired + 1 } },
  }
  action workerReadsDesired(w) = s' = { ...s, workers: s.workers.set(w, { read: s.database.desired }) }

  action workerApplies(w) = {
    val v = s.workers.get(w).read
    all {
      v > 0,
//S
      v >= s.provider.applied,
//T
//E
      s' = { ...s, provider: { applied: v, newest: if (v > s.provider.newest) v else s.provider.newest } },
    }
  }

  action step = {
    nondet w = Workers.oneOf()
    any { userEdits, workerReadsDesired(w), workerApplies(w) }
  }

  invariant neverGoesBack = s.provider.applied == s.provider.newest
}
