// Exercise 7.1: election, expiry, and a leader that does not know it lost.
// Run: ./check 7.1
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
//S
    s.leaseOwner == 0,
    s.epoch < MaxEpoch,
    s' = { leaseOwner: p, epoch: s.epoch + 1, localEpoch: s.localEpoch.set(p, s.epoch + 1) },
//T
    false, // TODO guards
    s' = { ...s, epoch: s.epoch }, // TODO update; map update: m.set(key, value)
//E
  }

  // The lease runs out. Who gets told? Decide what may change here.
  action expire = all {
//S
    s.leaseOwner != 0,
    s' = { ...s, leaseOwner: 0 },
//T
    false, // TODO
    s' = { ...s, epoch: s.epoch }, // TODO
//E
  }

  action step = {
    nondet p = Pods.oneOf()
    any { elect(p), expire }
  }

  // Some pod was once a leader (localEpoch > 0) and is behind the current epoch.
//S
  observation staleLeaderExists = Pods.exists(p => and {
    s.localEpoch.get(p) > 0,
    s.localEpoch.get(p) < s.epoch,
  })
//T
  observation staleLeaderExists = false // TODO: Pods.exists(p => ...)
//E

  // No two pods ever hold the same non-zero generation.
//S
  invariant epochsUnique = Pods.forall(p => Pods.forall(q =>
    (p != q and s.localEpoch.get(p) > 0) implies s.localEpoch.get(p) != s.localEpoch.get(q)))
//T
  invariant epochsUnique = true // TODO: two nested foralls
//E
}
