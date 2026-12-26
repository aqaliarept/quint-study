// Exercise 24.1: idempotent, and still wrong.
// Two workers (service instances without a leader) read the desired state and apply it:
// "ensure version v".
// Applying the same version twice is harmless. Run the model to see what isn't,
// then add ONE guard to `apply`. The provider compares versions atomically
// (like ETag / If-Match). Run: ./check 24.1
module desired {
  pure val Workers = Set(1, 2)

  type State = {
    desired: int,          // version the user wants, grows with every edit
    read: int -> int,      // version each worker read last, 0 = none
    applied: int,          // version at the provider
    newest: int,           // history, for the invariant only: highest ever applied
  }
  var s: State

  action init = s' = { desired: 1, read: Workers.mapBy(_ => 0), applied: 0, newest: 0 }

  action edit = all { s.desired < 4, s' = { ...s, desired: s.desired + 1 } }
  action readDesired(w) = s' = { ...s, read: s.read.set(w, s.desired) }

  action apply(w) = {
    val v = s.read.get(w)
    all {
      v > 0,
//S
      v >= s.applied,
//T
//E
      s' = { ...s, applied: v, newest: if (v > s.newest) v else s.newest },
    }
  }

  action step = {
    nondet w = Workers.oneOf()
    any { edit, readDesired(w), apply(w) }
  }

  invariant neverGoesBack = s.applied == s.newest
}
