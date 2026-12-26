// Exercise 12.1: fencing at the storage (Kleppmann's fencing token).
// 1. Run `quint run exercises/12/fencing.qnt` and watch a stale write land.
// 2. Repair `accept` in storage.qnt. Run: ./check 12.1
module fencing {
  import types.* from "./types"
  export types.*
  import lease as L from "./lease"
  import storage as S from "./storage"

  action init = all { L::init, S::init }

  action elect(p: int): bool = all { L::elect(p), S::stutter }
  action expire = all { L::expire, S::stutter }

  // A write by service instance p. The service instance sends the epoch it believes it holds.
  action write(p: int): bool = {
    val e = L::localEpoch.get(p)
    all { e > 0, S::accept(e), L::stutter }
  }

  action step = {
    nondet p = ServiceInstances.oneOf()
    any { elect(p), expire, write(p) }
  }

  val log = S::log

  // Once a newer leader has written, no older leader's write is accepted.
  invariant noStaleWrite =
    log.indices().forall(i => log.indices().forall(j =>
      i < j implies log[i] <= log[j]))
}
