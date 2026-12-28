// Exercise 18.1: a gateway that switches to a new epoch only after a drain: freeze, drain, activate.
// Run: ./check 18.1
module drain {
  type Mode = Open | Frozen

  var gateway: {
    mode: Mode,
    active: int,          // epoch whose requests the gateway admits
    pending: Set[int],    // the gateway's books: admitted, outcome not confirmed
  }
  var provider: {
    atApi: Set[int],      // requests that can still take effect
    log: List[int],       // effects at the provider, in order
  }
  var network: { replies: Set[int] }   // replies on their way back

  pure val Epochs = 1.to(3)

  action init = all {
    gateway' = {
      mode: Open,
      active: 1,
      pending: Set(),
    },
    provider' = {
      atApi: Set(),
      log: List(),
    },
    network' = { replies: Set() },
  }

  // A step in which nothing changes.
  action stutter = all {
    gateway' = gateway,
    provider' = provider,
    network' = network,
  }

  // (a) The gateway admits a request of epoch e and passes it to the provider.
  //     Only the active epoch may send, only while the gateway is open,
  //     and an epoch has at most one request whose outcome is not confirmed.
  //     Any other request is refused, and nothing changes.
  action gatewayAdmits(e) = all {
    provider.log.length() < 4,
//S
    gateway.mode == Open,
    e == gateway.active,
    not(gateway.pending.contains(e)),
//T
//~    false, // TODO guards
//E
    gateway' = {
      ...gateway,
      pending: gateway.pending.union(Set(e)),
    },
    provider' = {
      ...provider,
      atApi: provider.atApi.union(Set(e)),
    },
    network' = network,
  }

  action providerExecutes(e) = all {
    provider.atApi.contains(e),
    gateway' = gateway,
    provider' = {
      atApi: provider.atApi.exclude(Set(e)),
      log: provider.log.append(e),
    },
    network' = { replies: network.replies.union(Set(e)) },
  }
  action gatewayConfirms(e) = all {
    network.replies.contains(e),
    gateway' = {
      ...gateway,
      pending: gateway.pending.exclude(Set(e)),
    },
    provider' = provider,
    network' = { replies: network.replies.exclude(Set(e)) },
  }
  action replyLost(e) = all {
    network.replies.contains(e),
    gateway' = gateway,
    provider' = provider,
    network' = { replies: network.replies.exclude(Set(e)) },
  }

  action gatewayFreezes = all {
    gateway.mode == Open,
    gateway.active < 3,
    gateway' = {
      ...gateway,
      mode: Frozen,
    },
    provider' = provider,
    network' = network,
  }

  // (b) The gateway hands over to the next epoch and opens again. It may do so
  //     only after the freeze, once its books confirm every admitted request.
  action gatewayActivates = all {
//S
    gateway.mode == Frozen,
    gateway.pending == Set(),
    gateway' = {
      ...gateway,
      mode: Open,
      active: gateway.active + 1,
    },
    provider' = provider,
    network' = network,
//T
//~    false, // TODO
//~    gateway' = gateway,
//~    provider' = provider,
//~    network' = network,
//E
  }

  // The impatient variant: after a while, stop waiting and activate anyway.
  action gatewayActivatesAfterTimeout = all {
    gateway.mode == Frozen,
    gateway' = {
      mode: Open,
      active: gateway.active + 1,
      pending: Set(),
    },
    provider' = provider,
    network' = network,
  }

  action step = {
    nondet e = Epochs.oneOf()
    any {
      gatewayAdmits(e),
      providerExecutes(e),
      gatewayConfirms(e),
      replyLost(e),
      gatewayFreezes,
      gatewayActivates,
      stutter,
    }
  }
  action impatientStep = any {
    step,
    gatewayActivatesAfterTimeout,
  }

  invariant noStaleEffect =
    provider.log.indices().forall(i => provider.log.indices().forall(j =>
      i < j implies provider.log[i] <= provider.log[j]))

  // (c) Frozen, something is pending, but nothing is left at the provider
  //     and no reply is under way.
//S
  observation stuck = and {
    gateway.mode == Frozen, gateway.pending != Set(),
    provider.atApi == Set(), network.replies == Set(),
  }
//T
//~  observation stuck = false // TODO
//E
}
