// Exercise 18.1: a gateway that changes leaders safely: freeze, drain, activate.
// Run: ./check 18.1
module drain {
  type Mode = Open | Frozen
  type State = {
    mode: Mode,
    active: int,          // epoch that may send requests
    pending: Set[int],    // the gateway's books: admitted, outcome not confirmed
    atApi: Set[int],      // the provider: requests that can still take effect
    replies: Set[int],    // replies on their way back
    log: List[int],       // effects at the provider, in order
  }
  var s: State

  pure val Epochs = 1.to(3)

  action init = s' = {
    mode: Open, active: 1, pending: Set(), atApi: Set(), replies: Set(), log: List()
  }

  // (a) The gateway admits a request of epoch e and passes it to the provider.
  //     Only the active epoch may send, only while the gateway is open,
  //     and an epoch has at most one request whose outcome is not confirmed.
  action admit(e) = all {
    s.log.length() < 4,
//S
    s.mode == Open, e == s.active, not(s.pending.contains(e)),
//T
    false, // TODO guards
//E
    s' = { ...s, pending: s.pending.union(Set(e)), atApi: s.atApi.union(Set(e)) },
  }

  action effect(e) = all {
    s.atApi.contains(e),
    s' = { ...s, atApi: s.atApi.exclude(Set(e)), replies: s.replies.union(Set(e)), log: s.log.append(e) },
  }
  action confirm(e) = all {
    s.replies.contains(e),
    s' = { ...s, replies: s.replies.exclude(Set(e)), pending: s.pending.exclude(Set(e)) },
  }
  action loseReply(e) = all {
    s.replies.contains(e), s' = { ...s, replies: s.replies.exclude(Set(e)) },
  }

  action freeze = all { s.mode == Open, s.active < 3, s' = { ...s, mode: Frozen } }

  // (b) The gateway hands over to the next epoch and opens again. It may do so
  //     only after the freeze, once its books confirm every admitted request.
  action activate = all {
//S
    s.mode == Frozen, s.pending == Set(),
    s' = { ...s, mode: Open, active: s.active + 1 },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // The impatient variant: after a while, stop waiting and activate anyway.
  action activateAfterTimeout = all {
    s.mode == Frozen,
    s' = { ...s, mode: Open, active: s.active + 1, pending: Set() },
  }

  action step = {
    nondet e = Epochs.oneOf()
    any { admit(e), effect(e), confirm(e), loseReply(e), freeze, activate, s' = s }
  }
  action impatientStep = any { step, activateAfterTimeout }

  invariant noStaleEffect =
    s.log.indices().forall(i => s.log.indices().forall(j =>
      i < j implies s.log[i] <= s.log[j]))

  // (c) The price: Frozen, something is pending, but nothing is left at the provider
  //     and no reply is under way. The gateway waits for a message that will
  //     never come.
//S
  observation stuck = and {
    s.mode == Frozen, s.pending != Set(), s.atApi == Set(), s.replies == Set(),
  }
//T
  observation stuck = false // TODO
//E
}
