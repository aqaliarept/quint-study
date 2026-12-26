// Exercise 18.1: a gateway that changes leaders safely: freeze, drain, activate.
// Run: ./check 18.1
module drain {
  type Mode = Open | Frozen

  // One field for each part of the system. An action names the parts it changes
  // and copies the others with ...s.
  type State = {
    gateway: {
      mode: Mode,
      active: int,          // epoch that may send requests
      pending: Set[int],    // the gateway's books: admitted, outcome not confirmed
    },
    provider: {
      atApi: Set[int],      // requests that can still take effect
      log: List[int],       // effects at the provider, in order
    },
    network: { replies: Set[int] },   // replies on their way back
  }
  var s: State

  pure val Epochs = 1.to(3)

  action init = s' = {
    gateway: { mode: Open, active: 1, pending: Set() },
    provider: { atApi: Set(), log: List() },
    network: { replies: Set() },
  }

  // (a) The gateway admits a request of epoch e and passes it to the provider.
  //     Only the active epoch may send, only while the gateway is open,
  //     and an epoch has at most one request whose outcome is not confirmed.
  action gatewayAdmits(e) = all {
    s.provider.log.length() < 4,
//S
    s.gateway.mode == Open, e == s.gateway.active, not(s.gateway.pending.contains(e)),
//T
    false, // TODO guards
//E
    s' = { ...s,
      gateway: { ...s.gateway, pending: s.gateway.pending.union(Set(e)) },
      provider: { ...s.provider, atApi: s.provider.atApi.union(Set(e)) },
    },
  }

  action providerExecutes(e) = all {
    s.provider.atApi.contains(e),
    s' = { ...s,
      provider: { atApi: s.provider.atApi.exclude(Set(e)), log: s.provider.log.append(e) },
      network: { replies: s.network.replies.union(Set(e)) },
    },
  }
  action gatewayConfirms(e) = all {
    s.network.replies.contains(e),
    s' = { ...s,
      gateway: { ...s.gateway, pending: s.gateway.pending.exclude(Set(e)) },
      network: { replies: s.network.replies.exclude(Set(e)) },
    },
  }
  action replyLost(e) = all {
    s.network.replies.contains(e),
    s' = { ...s, network: { replies: s.network.replies.exclude(Set(e)) } },
  }

  action gatewayFreezes = all {
    s.gateway.mode == Open, s.gateway.active < 3,
    s' = { ...s, gateway: { ...s.gateway, mode: Frozen } },
  }

  // (b) The gateway hands over to the next epoch and opens again. It may do so
  //     only after the freeze, once its books confirm every admitted request.
  action gatewayActivates = all {
//S
    s.gateway.mode == Frozen, s.gateway.pending == Set(),
    s' = { ...s, gateway: { ...s.gateway, mode: Open, active: s.gateway.active + 1 } },
//T
    false, s' = { ...s }, // TODO
//E
  }

  // The impatient variant: after a while, stop waiting and activate anyway.
  action gatewayActivatesAfterTimeout = all {
    s.gateway.mode == Frozen,
    s' = { ...s, gateway: { mode: Open, active: s.gateway.active + 1, pending: Set() } },
  }

  action step = {
    nondet e = Epochs.oneOf()
    any {
      gatewayAdmits(e), providerExecutes(e), gatewayConfirms(e), replyLost(e),
      gatewayFreezes, gatewayActivates, s' = s,
    }
  }
  action impatientStep = any { step, gatewayActivatesAfterTimeout }

  invariant noStaleEffect =
    s.provider.log.indices().forall(i => s.provider.log.indices().forall(j =>
      i < j implies s.provider.log[i] <= s.provider.log[j]))

  // (c) The price: Frozen, something is pending, but nothing is left at the provider
  //     and no reply is under way. The gateway waits for a message that will
  //     never come.
//S
  observation stuck = and {
    s.gateway.mode == Frozen, s.gateway.pending != Set(),
    s.provider.atApi == Set(), s.network.replies == Set(),
  }
//T
  observation stuck = false // TODO
//E
}
