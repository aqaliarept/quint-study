// Exercise 11.1: fencing at the storage (Kleppmann's fencing token).
// 1. Run `quint run exercises/11/fencing.qnt` and watch a stale write land.
// 2. Repair `write` so that the STORAGE rejects old epochs. Storage only knows
//    `s.highest` and the epoch that arrives with the request. It cannot see
//    s.epoch or s.leaseOwner. Run: ./check 11.1
module fencing {
  pure val Pods = Set(1, 2)

  type State = {
    leaseOwner: int, epoch: int, localEpoch: int -> int,
    highest: int,      // storage: the highest epoch accepted so far
    log: List[int],    // storage: epochs of accepted writes, in order
  }
  var s: State

  action init = s' = {
    leaseOwner: 0, epoch: 0, localEpoch: Pods.mapBy(_ => 0), highest: 0, log: List()
  }

  action elect(p) = all {
    s.leaseOwner == 0, s.epoch < 3,
    s' = { ...s, leaseOwner: p, epoch: s.epoch + 1, localEpoch: s.localEpoch.set(p, s.epoch + 1) },
  }
  action expire = all { s.leaseOwner != 0, s' = { ...s, leaseOwner: 0 } }

  action write(p) = {
    val e = s.localEpoch.get(p)   // the epoch sent with the request
    all {
      e > 0, s.log.length() < 4,
//S
      e >= s.highest,
      s' = { ...s, log: s.log.append(e), highest: e },
//T
      s' = { ...s, log: s.log.append(e) },
//E
    }
  }

  action step = {
    nondet p = Pods.oneOf()
    any { elect(p), expire, write(p) }
  }

  // Once a newer leader has written, no older leader's write is accepted.
  invariant noStaleWrite =
    s.log.indices().forall(i => s.log.indices().forall(j =>
      i < j implies s.log[i] <= s.log[j]))
}
