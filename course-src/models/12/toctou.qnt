// Exercise 12.2: time of check, time of use.
// A proxy in front of the provider's API, which knows nothing about epochs.
// `proxyChecksAndForwards` checks the epoch and calls the provider in ONE step, and the
// invariant passes. Split it into proxyChecks(e) and proxyForwards(e):
//   proxyChecks(e):   e is the active epoch; e enters `proxy.checked`
//   proxyForwards(e): e leaves `proxy.checked`; e is appended to `provider.log`
// Use both in `step` instead of proxyChecksAndForwards. Run: ./check 12.2
module toctou {
  // One field for each part of the system.
  type State = {
    coordination: { active: int },  // the current epoch
    proxy: { checked: Set[int] },   // requests that passed the check, by epoch
    provider: { log: List[int] },   // effects at the provider, in order
  }
  var s: State

  pure val Epochs = 1.to(3)

  action init = s' = { coordination: { active: 1 }, proxy: { checked: Set() }, provider: { log: List() } }
  action leaderChanges = all {
    s.coordination.active < 3, s' = { ...s, coordination: { active: s.coordination.active + 1 } },
  }

//S
  action proxyChecks(e) = all {
    e == s.coordination.active, s.provider.log.length() < 4,
    s' = { ...s, proxy: { checked: s.proxy.checked.union(Set(e)) } },
  }
  action proxyForwards(e) = all {
    s.proxy.checked.contains(e), s.provider.log.length() < 4,
    s' = { ...s,
      proxy: { checked: s.proxy.checked.exclude(Set(e)) },
      provider: { log: s.provider.log.append(e) },
    },
  }

  action step = {
    nondet e = Epochs.oneOf()
    any { leaderChanges, proxyChecks(e), proxyForwards(e), s' = s }
  }
//T
  action proxyChecksAndForwards(e) = all {
    e == s.coordination.active, s.provider.log.length() < 4,
    s' = { ...s, provider: { log: s.provider.log.append(e) } },
  }

  action step = {
    nondet e = Epochs.oneOf()
    any { leaderChanges, proxyChecksAndForwards(e), s' = s }
  }
//E

  // No effect of an old epoch lands after an effect of a newer one.
  invariant noStaleEffect =
    s.provider.log.indices().forall(i => s.provider.log.indices().forall(j =>
      i < j implies s.provider.log[i] <= s.provider.log[j]))
}
