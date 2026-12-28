// Exercise 12.1: fencing at the storage (Kleppmann's fencing token).
// 1. Check noStaleWrite with TLC (the command is in the lesson) and read the result.
// 2. Repair `storageAccepts` in storage.qnt. Run: ./check 12.1
module fencing {
  import types.* from "./types"
  export types.*
  import lease as L from "./lease"
  import storage as S from "./storage"

  action init = all {
    L::init,
    S::init,
  }

  action instanceRequestsLease(p: int): bool = all {
    L::instanceRequestsLease(p),
    S::stutter,
  }
  action leaseExpires = all {
    L::leaseExpires,
    S::stutter,
  }

  // Service instance p writes. It sends the epoch it was given with its lease.
  action serviceWrites(p: int): bool = {
    val e = L::instances.get(p).localEpoch
    all {
      e > 0,
      S::storageAccepts(e),
      L::stutter,
    }
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any {
      instanceRequestsLease(p),
      leaseExpires,
      serviceWrites(p),
    }
  }

  val log = S::storage.log

  // Once a newer leader has written, no older leader's write is accepted.
  invariant noStaleWrite =
    log.indices().forall(i => log.indices().forall(j =>
      i < j implies log[i] <= log[j]))
}
