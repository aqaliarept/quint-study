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

  // Pod p wins an election. An election takes place only while nobody holds
  // the lease, and the model stops after MaxEpoch elections.
  action elect(p) = all {
    s.leaseOwner == 0,
    s.epoch < MaxEpoch,
    s' = { leaseOwner: p, epoch: s.epoch + 1, localEpoch: s.localEpoch.set(p, s.epoch + 1) },
  }

  // The lease runs out. Who gets told? Decide what may change here.
  action expire = all {
    s.leaseOwner != 0,
    s' = { ...s, leaseOwner: 0 },
  }

  action step = {
    nondet p = Pods.oneOf()
    any { elect(p), expire }
  }

  // Some pod that was a leader once still believes in an older generation
  // than the newest leader.
  observation staleLeaderExists = Pods.exists(p => and {
    s.localEpoch.get(p) > 0,
    s.localEpoch.get(p) < s.epoch,
  })

  // No two pods ever hold the same non-zero generation.
  invariant epochsUnique = Pods.forall(p => Pods.forall(q =>
    (p != q and s.localEpoch.get(p) > 0) implies s.localEpoch.get(p) != s.localEpoch.get(q)))
}
