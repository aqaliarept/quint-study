// Exercise 6.2: the bug that a convenient model hides.
// `serviceCallsProvider` sends, creates and reads the reply in ONE step, and the invariant passes.
// 1. Run `quint run exercises/06/atomic.qnt`: no violation.
// 2. Split serviceCallsProvider into serviceSends(t), providerCreates(t) and
//    serviceReadsSuccess(t), and put all three in `step` instead of
//    serviceCallsProvider. Leave the other actions alone.
// 3. Run again and read the counterexample. Run: ./check 6.2
module atomic {
  type Phase = Idle | Busy | Created

  // One field for each part of the system, as in exercise 6.1.
  type State = {
    database: { phase: Phase, counter: int },         // the resource record
    service: { ready: Set[int] },                     // the memory of the service
    network: { inFlight: Set[int], ok: Set[int] },    // requests and replies
    provider: { created: int },                       // the resources that exist
  }
  var s: State

  pure val Tokens = 1.to(2)

  action init = s' = {
    database: { phase: Idle, counter: 0 },
    service: { ready: Set() },
    network: { inFlight: Set(), ok: Set() },
    provider: { created: 0 },
  }

  action serviceReserves = all {
    s.database.phase == Idle, s.database.counter < 2,
    s' = { ...s,
      database: { phase: Busy, counter: s.database.counter + 1 },
      service: { ready: Set(s.database.counter + 1) },
    },
  }

  // Looks careful: every request not sent yet is cancelled before unlocking.
  action timeoutFiresAndResets = all {
    s.database.phase == Busy,
    s' = { ...s,
      database: { ...s.database, phase: Idle },
      service: { ready: Set() },
    },
  }

//S
  action serviceSends(t) = all {
    s.service.ready.contains(t),
    s' = { ...s,
      service: { ready: s.service.ready.exclude(Set(t)) },
      network: { ...s.network, inFlight: s.network.inFlight.union(Set(t)) },
    },
  }

  action providerCreates(t) = all {
    s.network.inFlight.contains(t),
    s' = { ...s,
      network: { inFlight: s.network.inFlight.exclude(Set(t)), ok: s.network.ok.union(Set(t)) },
      provider: { created: s.provider.created + 1 },
    },
  }

  action serviceReadsSuccess(t) = all {
    s.database.phase == Busy, s.network.ok.contains(t),
    s' = { ...s,
      database: { ...s.database, phase: Created },
      network: { ...s.network, ok: s.network.ok.exclude(Set(t)) },
    },
  }

  action step = {
    nondet t = Tokens.oneOf()
    any { serviceReserves, timeoutFiresAndResets, serviceSends(t), providerCreates(t), serviceReadsSuccess(t) }
  }
//T
  action serviceCallsProvider(t) = all {
    s.database.phase == Busy, s.service.ready.contains(t),
    s' = { ...s,
      database: { ...s.database, phase: Created },
      service: { ready: Set() },
      provider: { created: s.provider.created + 1 },
    },
  }

  action step = {
    nondet t = Tokens.oneOf()
    any { serviceReserves, timeoutFiresAndResets, serviceCallsProvider(t) }
  }
//E

  invariant noDuplicateResource = s.provider.created <= 1
}
