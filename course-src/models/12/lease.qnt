// The coordination service of lesson 9: who leads, and with which epoch.
module lease {
  import types.* from "./types"

  // One variable for each part of the system, as the state fields of lesson 9.
  var coordination: { leaseOwner: int, epoch: int }  // the lease (0 = nobody) and the epoch of the latest election
  var instances: int -> { localEpoch: int }          // the epoch each service instance believes it holds

  action init = all {
    coordination' = {
      leaseOwner: 0,
      epoch: 0,
    },
    instances' = ServiceInstances.mapBy(_ => { localEpoch: 0 }),
  }

  action coordinationElects(p: int): bool = all {
    coordination.leaseOwner == 0, coordination.epoch < 3,
    coordination' = {
      leaseOwner: p,
      epoch: coordination.epoch + 1,
    },
    instances' = instances.set(p, { localEpoch: coordination.epoch + 1 }),
  }

  action leaseExpires = all {
    coordination.leaseOwner != 0,
    coordination' = {
      ...coordination,
      leaseOwner: 0,
    },
    instances' = instances,
  }

  action stutter = all {
    coordination' = coordination,
    instances' = instances,
  }
}
