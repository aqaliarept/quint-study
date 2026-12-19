// Exercise 9.1: election, expiry, and a leader that does not know it lost.
// Run: ./check 9.1
module lease {
  pure val Pods = Set(1, 2)
  pure val MaxEpoch = 3

  type State = {
    leaseOwner: int,          // 0 means nobody
    epoch: int,               // generation of the newest leader
    localEpoch: int -> int,   // what each pod BELIEVES its generation is
  }
  var s: State

  action init = s' = { leaseOwner: 0, epoch: 0, localEpoch: Pods.mapBy(_ => 0) }

  // Only when nobody owns the lease and epoch < MaxEpoch.
  // p becomes owner, epoch grows by one, p remembers the new epoch.
  action elect(p) = all {
    false, // TODO guards
    s' = { ...s, epoch: s.epoch }, // TODO update; map update: m.set(key, value)
  }

  // The lease runs out. Who gets told? Decide what may change here.
  action expire = all {
    false, // TODO
    s' = { ...s, epoch: s.epoch }, // TODO
  }

  action step = {
    nondet p = Pods.oneOf()
    any { elect(p), expire }
  }

  // Some pod was once a leader (localEpoch > 0) and is behind the current epoch.
  observation staleLeaderExists = false // TODO: Pods.exists(p => ...)

  // No two pods ever hold the same non-zero generation.
  invariant epochsUnique = true // TODO: two nested foralls
}
