// Exercise 12.2: a proxy that checks the epoch before it calls the provider.
// A proxy in front of the provider's API, which knows nothing about epochs.
// `proxyChecksAndForwards` checks the epoch and calls the provider in ONE step.
// Split it into proxyChecks(e) and proxyForwards(e):
//   proxyChecks(e):   e is the current epoch (coordination.leaseEpoch); e enters `proxy.checked`
//   proxyForwards(e): e leaves `proxy.checked`; e is appended to `provider.log`
// Use both in `step` instead of proxyChecksAndForwards. Run: ./check 12.2
module toctou {
  var coordination: { leaseEpoch: int }  // the current epoch
  var proxy: { checked: Set[int] }   // requests that passed the check, by epoch
  var provider: { log: List[int] }   // effects at the provider, in order

  pure val Epochs = 1.to(3)

  action init = all {
    coordination' = { leaseEpoch: 1 },
    proxy' = { checked: Set() },
    provider' = { log: List() },
  }
  // A step in which nothing changes.
  action stutter = all {
    coordination' = coordination,
    proxy' = proxy,
    provider' = provider,
  }

  action leaderChanges = all {
    coordination.leaseEpoch < 3,
    coordination' = { leaseEpoch: coordination.leaseEpoch + 1 },
    proxy' = proxy,
    provider' = provider,
  }

//S
  action proxyChecks(e) = all {
    e == coordination.leaseEpoch,
    provider.log.length() < 4,
    coordination' = coordination,
    proxy' = { checked: proxy.checked.union(Set(e)) },
    provider' = provider,
  }
  action proxyForwards(e) = all {
    proxy.checked.contains(e),
    provider.log.length() < 4,
    coordination' = coordination,
    proxy' = { checked: proxy.checked.exclude(Set(e)) },
    provider' = { log: provider.log.append(e) },
  }

  action step = {
    nondet e = Epochs.oneOf()
    any {
      leaderChanges,
      proxyChecks(e),
      proxyForwards(e),
      stutter,
    }
  }
//T
//~  action proxyChecksAndForwards(e) = all {
//~    e == coordination.leaseEpoch,
//~    provider.log.length() < 4,
//~    coordination' = coordination,
//~    proxy' = proxy,
//~    provider' = { log: provider.log.append(e) },
//~  }
//~
//~  action step = {
//~    nondet e = Epochs.oneOf()
//~    any {
//~      leaderChanges,
//~      proxyChecksAndForwards(e),
//~      stutter,
//~    }
//~  }
//E

  // No effect of an old epoch lands after an effect of a newer one.
  invariant noStaleEffect =
    provider.log.indices().forall(i => provider.log.indices().forall(j =>
      i < j implies provider.log[i] <= provider.log[j]))
}
