// Exercise 6.2: check the atomic model, then split it.
// `serviceCallsProvider` sends, creates and reads the reply in ONE step.
// 1. Run `quint run` and `quint verify` on this model, as in the lesson.
// 2. Split serviceCallsProvider into serviceSends(t), providerCreates(t) and
//    serviceReadsSuccess(t), and put all three in `step` instead of
//    serviceCallsProvider. Leave the other actions alone.
// 3. Run both commands again and compare the results. Run: ./check 6.2
module atomic {
  type Phase = Idle | Busy | Created

  // the resource record
  var database: {
    phase: Phase,
    counter: int,
  }
  var service: { ready: Set[int] }                     // the memory of the service
  // requests and replies
  var network: {
    inFlight: Set[int],
    ok: Set[int],
  }
  var provider: { created: int }                       // the resources that exist

  pure val Tokens = 1.to(2)

  action init = all {
    database' = {
      phase: Idle,
      counter: 0,
    },
    service' = { ready: Set() },
    network' = {
      inFlight: Set(),
      ok: Set(),
    },
    provider' = { created: 0 },
  }

  action serviceReserves = all {
    database.phase == Idle,
    database.counter < 2,
    database' = {
      phase: Busy,
      counter: database.counter + 1,
    },
    service' = { ready: Set(database.counter + 1) },
    network' = network,
    provider' = provider,
  }

  // The timeout cancels every request that was not sent yet, then returns the resource record to `Idle`.
  action timeoutFiresAndResets = all {
    database.phase == Busy,
    database' = {
      ...database,
      phase: Idle,
    },
    service' = { ready: Set() },
    network' = network,
    provider' = provider,
  }

//S
  action serviceSends(t) = all {
    service.ready.contains(t),
    database' = database,
    service' = { ready: service.ready.exclude(Set(t)) },
    network' = {
      ...network,
      inFlight: network.inFlight.union(Set(t)),
    },
    provider' = provider,
  }

  action providerCreates(t) = all {
    network.inFlight.contains(t),
    database' = database,
    service' = service,
    network' = {
      inFlight: network.inFlight.exclude(Set(t)),
      ok: network.ok.union(Set(t)),
    },
    provider' = { created: provider.created + 1 },
  }

  action serviceReadsSuccess(t) = all {
    database.phase == Busy,
    network.ok.contains(t),
    database' = {
      ...database,
      phase: Created,
    },
    service' = service,
    network' = {
      ...network,
      ok: network.ok.exclude(Set(t)),
    },
    provider' = provider,
  }

  action step = {
    nondet t = Tokens.oneOf()
    any {
      serviceReserves,
      timeoutFiresAndResets,
      serviceSends(t),
      providerCreates(t),
      serviceReadsSuccess(t),
    }
  }
//T
//~  action serviceCallsProvider(t) = all {
//~    database.phase == Busy,
//~    service.ready.contains(t),
//~    database' = {
//~      ...database,
//~      phase: Created,
//~    },
//~    service' = { ready: Set() },
//~    network' = network,
//~    provider' = { created: provider.created + 1 },
//~  }
//~
//~  action step = {
//~    nondet t = Tokens.oneOf()
//~    any {
//~      serviceReserves,
//~      timeoutFiresAndResets,
//~      serviceCallsProvider(t),
//~    }
//~  }
//E

  invariant noDuplicateResource = provider.created <= 1
}
