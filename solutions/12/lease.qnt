// The coordination service of lesson 9: who leads, and with which epoch.
module lease {
  import types.* from "./types"

  // One variable for each part of the system, as the state fields of lesson 9.
  // the lease (0 = nobody) and the epoch of the latest acquisition
  var coordination: {
    leaseOwner: int,
    leaseEpoch: int,
  }
  var instances: int -> { localEpoch: int }          // the epoch each service instance was given with its lease

  action init = all {
    coordination' = {
      leaseOwner: 0,
      leaseEpoch: 0,
    },
    instances' = ServiceInstances.mapBy(_ => { localEpoch: 0 }),
  }

  // Service instance p requests the lease. A free lease goes to p with the next epoch (at
  // most 3 epochs); the owner renews and nothing changes; any other request is refused.
  action instanceRequestsLease(p: int): bool =
    if (coordination.leaseOwner == 0) all {
      coordination.leaseEpoch < 3,
      coordination' = {
        leaseOwner: p,
        leaseEpoch: coordination.leaseEpoch + 1,
      },
      instances' = instances.set(p, { localEpoch: coordination.leaseEpoch + 1 }),
    } else if (coordination.leaseOwner == p) all {
      coordination' = coordination,
      instances' = instances,
    } else all {
      coordination' = coordination,
      instances' = instances.set(p, { localEpoch: 0 }),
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
