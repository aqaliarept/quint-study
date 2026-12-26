// Exercise 12.2: time of check, time of use.
// A proxy in front of the provider's API, which knows nothing about epochs. `proxy` checks the
// epoch and calls the provider in ONE step, and the invariant passes.
// Split it into validate(e) and execute(e):
//   validate(e): e is the active epoch; e enters `checked`
//   execute(e):  e leaves `checked`; e is appended to `log`
// Use both in `step` instead of proxy. Run: ./check 12.2
module toctou {
  type State = {
    active: int,         // the current epoch
    checked: Set[int],   // requests that passed the check, by epoch
    log: List[int],      // effects at the provider, in order
  }
  var s: State

  pure val Epochs = 1.to(3)

  action init = s' = { active: 1, checked: Set(), log: List() }
  action newLeader = all { s.active < 3, s' = { ...s, active: s.active + 1 } }

//S
  action validate(e) = all {
    e == s.active, s.log.length() < 4,
    s' = { ...s, checked: s.checked.union(Set(e)) },
  }
  action execute(e) = all {
    s.checked.contains(e), s.log.length() < 4,
    s' = { ...s, checked: s.checked.exclude(Set(e)), log: s.log.append(e) },
  }

  action step = {
    nondet e = Epochs.oneOf()
    any { newLeader, validate(e), execute(e), s' = s }
  }
//T
  action proxy(e) = all {
    e == s.active, s.log.length() < 4,
    s' = { ...s, log: s.log.append(e) },
  }

  action step = {
    nondet e = Epochs.oneOf()
    any { newLeader, proxy(e), s' = s }
  }
//E

  // No effect of an old epoch lands after an effect of a newer one.
  invariant noStaleEffect =
    s.log.indices().forall(i => s.log.indices().forall(j =>
      i < j implies s.log[i] <= s.log[j]))
}
