// Exercise 24.1: idempotent, and still wrong.
// Two workers (service instances without a leader) read the desired state and apply it:
// "ensure version v".
// Applying the same version twice is harmless. Run the model to see what isn't,
// then add ONE guard to `workerApplies`. The provider compares versions atomically
// (like ETag / If-Match). Run: ./check 24.1
module desired {
  pure val Workers = Set(1, 2)

  var database: { desired: int }       // version the user wants, grows with every edit
  var workers: int -> { read: int }    // version each worker read last, 0 = none
  var provider: {
    applied: int,                      // version at the provider
    newest: int,                       // history, for the invariant only: highest ever applied
  }

  action init = all {
    database' = { desired: 1 },
    workers' = Workers.mapBy(_ => { read: 0 }),
    provider' = {
      applied: 0,
      newest: 0,
    },
  }

  action userEdits = all {
    database.desired < 4,
    database' = { desired: database.desired + 1 },
    workers' = workers,
    provider' = provider,
  }
  action workerReadsDesired(w) = all {
    database' = database,
    workers' = workers.set(w, { read: database.desired }),
    provider' = provider,
  }

  action workerApplies(w) = {
    val v = workers.get(w).read
    all {
      v > 0,
//S
      v >= provider.applied,
//T
//E
      database' = database,
      workers' = workers,
      provider' = {
        applied: v,
        newest: if (v > provider.newest) v else provider.newest,
      },
    }
  }

  action step = {
    nondet w = Workers.oneOf()
    any { userEdits, workerReadsDesired(w), workerApplies(w) }
  }

  invariant neverGoesBack = provider.applied == provider.newest
}
