// The coordination service of lesson 9: who leads, and with which epoch.
module lease {
  import types.* from "./types"

  var leaseOwner: int             // 0 = nobody holds the lease
  var epoch: int                  // the epoch of the latest election
  var localEpoch: int -> int      // the epoch each service instance believes it holds

  action init = all { leaseOwner' = 0, epoch' = 0, localEpoch' = ServiceInstances.mapBy(_ => 0) }

  action elect(p: int): bool = all {
    leaseOwner == 0, epoch < 3,
    leaseOwner' = p,
    epoch' = epoch + 1,
    localEpoch' = localEpoch.set(p, epoch + 1),
  }

  action expire = all {
    leaseOwner != 0,
    leaseOwner' = 0, epoch' = epoch, localEpoch' = localEpoch,
  }

  action stutter = all { leaseOwner' = leaseOwner, epoch' = epoch, localEpoch' = localEpoch }
}
